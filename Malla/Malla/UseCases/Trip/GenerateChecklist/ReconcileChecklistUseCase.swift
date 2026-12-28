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

    /// A partial removal detaches the bag and its rows. Replacing all bags transfers them.
    func execute(
        previous: Trip,
        revised: Trip,
        items: [Items],
        isLegacyReturn: Bool,
        excludedIDs: Set<String> = [],
        recoveredItemIDs: Set<UUID> = []
    ) -> Changes {
        var changes = Changes(excludedIDs: excludedIDs)
        let old = generator.execute(for: previous)
        let new = generator.execute(for: revised)
        let previousBags = Set(previous.luggageIDs)
        let selectedBags = Set(revised.luggageIDs)
        let replacesAll = previousBags.isDisjoint(with: selectedBags)
        let detached = replacesAll ? [] : previousBags.subtracting(selectedBags)
        let rows = items.filter { $0.tripID == revised.id && $0.isReturn == isLegacyReturn }
        // Reattaching a populated bag can change its position in the picker. Keep its
        // stored contents instead of redistributing essentials and extras by position.
        let added = selectedBags.subtracting(previousBags)
        let emptyNewBags = added.subtracting(rows.compactMap(\.luggageID))
        let reordered = previousBags == selectedBags && previous.luggageIDs != revised.luggageIDs
        let redistribute = replacesAll || reordered || !emptyNewBags.isEmpty
        var present = Set<String>()

        for item in rows {
            // Count detached and recovered suggestions so they aren't generated again.
            if item.luggageID.map(detached.contains) == true || recoveredItemIDs.contains(item.id) {
                if !isLegacyReturn, !item.isCustom,
                   let key = item.catalogID ?? old.first(where: { $0.name == item.name })?.catalogID
                    ?? new.first(where: { $0.name == item.name })?.catalogID {
                    present.insert(key)
                }
                continue
            }
            var updated = item
            if item.luggageID.map(selectedBags.contains) != true {
                updated.luggageID = revised.luggageIDs.first
            }
            if !isLegacyReturn, !item.isCustom,
               let key = item.catalogID ?? old.first(where: { $0.name == item.name })?.catalogID {
                present.insert(key)
                updated.catalogID = key
                let keep = reconcile(
                    &updated,
                    before: old.first { $0.catalogID == key },
                    after: new.first { $0.catalogID == key },
                    redistribute: redistribute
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
    private func reconcile(_ item: inout Items, before: ChecklistItem?, after: ChecklistItem?,
                           redistribute: Bool) -> Bool {
        // Infer legacy overrides once, before a later trip duration can mask them.
        if item.isQuantityEdited == nil, let before {
            item.isQuantityEdited = item.quantity != before.quantity
        }
        guard let after else {
            return before == nil || item.isChecked || item.isQuantityEdited != false
        }
        if redistribute { item.luggageID = after.luggageID }
        if item.isQuantityEdited == false {
            item.quantity = after.quantity
        }
        return true
    }
}
