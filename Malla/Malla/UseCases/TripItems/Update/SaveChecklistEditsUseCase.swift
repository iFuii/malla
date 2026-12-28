import Foundation

/// Identifies the deleted luggage and the destination
/// selected for recovering its checklist items.
nonisolated struct LuggageRecovery: Sendable {
    let sourceLuggageID: UUID
    let destinationLuggageID: UUID
}

/// Only explicit changes to the visible checklist are saved. Detaching a bag
/// leaves its stored rows available if the user adds it to the trip again.
nonisolated struct ChecklistEdits: Sendable {
    let tripID: UUID
    let luggageIDs: [UUID]
    let additions: [Items]
    let removals: Set<UUID>
    let quantities: [UUID: Int]
    /// Optional recovery requested during checklist editing.
    let recovery: LuggageRecovery?

    init(tripID: UUID, luggageIDs: [UUID], original: [Items], edited: [Items], recovery: LuggageRecovery? = nil) {
        self.tripID = tripID
        self.luggageIDs = luggageIDs
        self.recovery = recovery
        let bags = Set(luggageIDs)
        let retained = original.filter { item in
            item.luggageID.map { bags.contains($0) } == true
        }
        let before = Dictionary(uniqueKeysWithValues: retained.map { ($0.id, $0.quantity) })
        additions = edited.filter { before[$0.id] == nil }
        removals = Set(before.keys).subtracting(edited.map(\.id))
        quantities = Dictionary(uniqueKeysWithValues: edited.compactMap { item in
            guard let previous = before[item.id], previous != item.quantity else { return nil }
            return (item.id, item.quantity)
        })
    }

    var hasItemChanges: Bool { !additions.isEmpty || !removals.isEmpty || !quantities.isEmpty || recovery != nil }

    func validate() throws {
        guard !luggageIDs.isEmpty || !hasItemChanges else { throw ItemsUseCaseError.emptyLuggage }
        if let recovery {
            guard recovery.sourceLuggageID != recovery.destinationLuggageID,
                  luggageIDs.contains(recovery.destinationLuggageID) else {
                throw ItemsUseCaseError.notFound
            }
        }
        guard quantities.values.allSatisfy({ $0 > 0 }) else {
            throw ItemsUseCaseError.invalidQuantity
        }
        for item in additions {
            guard item.tripID == tripID, item.isCustom,
                  let bag = item.luggageID, luggageIDs.contains(bag) else {
                throw ItemsUseCaseError.notFound
            }
            guard !item.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw ItemsUseCaseError.emptyName
            }
            guard item.quantity > 0 else { throw ItemsUseCaseError.invalidQuantity }
        }
    }
}

protocol SaveChecklistEditsInputBoundary: Sendable {
    func execute(_ edits: ChecklistEdits) async throws
}

/// Validates the draft before committing its bag selection and item edits together.
struct SaveChecklistEditsUseCase: SaveChecklistEditsInputBoundary {
    let repository: any TripItemsRepository

    func execute(_ edits: ChecklistEdits) async throws {
        try edits.validate()
        try await repository.saveChecklistEdits(edits)
    }
}
