import Foundation

/// Only explicit changes to the visible checklist are saved. Detaching a bag
/// leaves its stored rows available if the user adds it to the trip again.
nonisolated struct ChecklistEdits: Sendable {
    let tripID: UUID
    let luggageIDs: [UUID]
    let additions: [Items]
    let removals: Set<UUID>
    let quantities: [UUID: Int]

    init(tripID: UUID, luggageIDs: [UUID], original: [Items], edited: [Items]) {
        self.tripID = tripID
        self.luggageIDs = luggageIDs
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

    var hasItemChanges: Bool { !additions.isEmpty || !removals.isEmpty || !quantities.isEmpty }

    func validate() throws {
        guard !luggageIDs.isEmpty else { throw ItemsUseCaseError.emptyLuggage }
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
