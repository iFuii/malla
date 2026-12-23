import Foundation

/// Compares the previous suggestions, the user's saved rows and the revised plan.
/// The repository applies the changes in the same transaction as the trip edit.
nonisolated struct ReconcileChecklistUseCase {
    struct Changes {
        var updates: [Items] = []
        var inserts: [Items] = []
        var deletions: Set<UUID> = []
        var excludedIDs: Set<String>
    }

    private let generator = GenerateChecklistUseCase()

    /// The caller supplies only the active list of this trip. A legacy return list is a
    /// packing snapshot, so only items whose bag was removed need to move.
    func execute(
        previous: Trip,
        revised: Trip,
        items: [Items],
        isLegacyReturn: Bool,
        excludedIDs: Set<String> = []
    ) -> Changes {
        var changes = Changes(excludedIDs: excludedIDs)
        let old = generator.execute(for: previous)
        let new = generator.execute(for: revised)
        var present = Set<String>()

        for item in items where item.tripID == revised.id && item.isReturn == isLegacyReturn {
            var updated = item
            if !revised.luggageIDs.contains(where: { $0 == item.luggageID }) {
                updated.luggageID = revised.luggageIDs.first
            }
            if !isLegacyReturn, !item.isCustom,
               let key = item.catalogID ?? old.first(where: { $0.name == item.name })?.catalogID {
                present.insert(key)
                updated.catalogID = key
                let keep = reconcile(
                    &updated,
                    before: old.first { $0.catalogID == key },
                    after: new.first { $0.catalogID == key }
                )
                if !keep {
                    changes.deletions.insert(item.id)
                    continue
                }
            }
            if updated != item { changes.updates.append(updated) }
        }

        guard !isLegacyReturn else { return changes }
        // A missing old suggestion was removed by the user. Remember it across type changes.
        changes.excludedIDs.formUnion(Set(old.compactMap(\.catalogID)).subtracting(present))
        for suggestion in new {
            guard let key = suggestion.catalogID, !present.contains(key),
                  !changes.excludedIDs.contains(key) else { continue }
            changes.inserts.append(Items(
                id: suggestion.id,
                name: suggestion.name,
                quantity: suggestion.quantity,
                size: suggestion.unitLiters,
                isEssencial: suggestion.isEssential,
                catalogID: key,
                luggageID: suggestion.luggageID,
                tripID: revised.id
            ))
        }
        return changes
    }

    /// Returns false only for obsolete extras that the user has not packed or edited.
    private func reconcile(_ item: inout Items, before: ChecklistItem?, after: ChecklistItem?) -> Bool {
        // Infer legacy overrides once, before a later trip duration can mask them.
        if item.isQuantityEdited == nil, let before {
            item.isQuantityEdited = item.quantity != before.quantity
        }
        guard let after else {
            return before == nil || item.isChecked || item.isQuantityEdited != false
        }
        item.luggageID = after.luggageID
        if item.isQuantityEdited == false {
            item.quantity = after.quantity
        }
        return true
    }
}
