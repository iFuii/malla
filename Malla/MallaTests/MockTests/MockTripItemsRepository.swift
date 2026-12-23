//
//  MockTripItemsRepository.swift
//  MallaTests
//
//  Created by Pedro Monge Silveira on 03/12/26.
//

import Foundation
@testable import Malla

/// In-memory double for ``TripItemsRepository`` used by the use case tests.
///
/// Filters reads and deletions by trip and bag. Tests can set ``legacyReturnTripIDs``
/// to simulate a trip whose checklist uses its saved return items.
final class MockTripItemsRepository: TripItemsRepository, @unchecked Sendable {

    private(set) var stored: [Items] = []
    private(set) var deletedCalls: [(ids: [UUID], luggageID: UUID, tripID: UUID?)] = []
    private(set) var updatedCalls: [(id: UUID, quantity: Int)] = []
    private(set) var checkedCalls: [(id: UUID, isChecked: Bool)] = []
    private(set) var createdItems: [Items] = []
    private(set) var createdLuggageIDs: [UUID] = []
    private(set) var getItemsCalls: [[UUID]] = []
    private(set) var getItemsByLuggageCalls: [(ids: [UUID], tripID: UUID?, isReturn: Bool)] = []
    var errorToThrow: Error?
    private(set) var getChecklistCalls: [
        (ids: [UUID], tripID: UUID)
    ] = []

    var legacyReturnTripIDs: Set<UUID> = []

    func seed(_ items: [Items]) {
        stored.append(contentsOf: items)
    }

    func create(_ item: Items, luggage id: UUID) async throws {
        if let errorToThrow { throw errorToThrow }

        createdItems.append(item)
        createdLuggageIDs.append(id)
        stored.append(item)
    }

    func delete(item ids: [UUID], luggage id: UUID, tripID: UUID?) async throws {
        if let errorToThrow { throw errorToThrow }

        deletedCalls.append((ids, id, tripID))
        stored.removeAll { item in
            ids.contains(item.id)
                && item.luggageID == id
                && (tripID == nil || item.tripID == tripID)
        }
    }

    func updateQuantity(id: UUID, quantity: Int) async throws {
        if let errorToThrow { throw errorToThrow }

        updatedCalls.append((id, quantity))

        guard let index = stored.firstIndex(where: { $0.id == id }) else { return }
        stored[index].quantity = quantity
        stored[index].isQuantityEdited = true
    }

    func updateChecked(id: UUID, isChecked: Bool) async throws {
        if let errorToThrow { throw errorToThrow }
        checkedCalls.append((id, isChecked))

        guard let index = stored.firstIndex(where: { $0.id == id }) else { return }
        stored[index].isChecked = isChecked
    }

    func saveChecklistEdits(_ edits: ChecklistEdits) async throws {
        if let errorToThrow { throw errorToThrow }
        stored.removeAll { $0.tripID == edits.tripID && edits.removals.contains($0.id) }
        for index in stored.indices where stored[index].tripID == edits.tripID {
            if let quantity = edits.quantities[stored[index].id] {
                stored[index].quantity = quantity
                stored[index].isQuantityEdited = true
            }
        }
        stored.append(contentsOf: edits.additions)
    }

    func resetChecklist(tripID: UUID) async throws {
        if let errorToThrow { throw errorToThrow }
        let source = legacyReturnTripIDs.contains(tripID)
        for index in stored.indices where stored[index].tripID == tripID && stored[index].isReturn == source {
            stored[index].isChecked = false
        }
    }

    func getItems(ids: [UUID]) async throws -> [Items] {
        if let errorToThrow { throw errorToThrow }
        getItemsCalls.append(ids)
        return stored.filter { ids.contains($0.id) }
    }

    func getItems(luggages ids: [UUID], tripID: UUID?, isReturn: Bool) async throws -> [Items] {
        if let errorToThrow { throw errorToThrow }
        getItemsByLuggageCalls.append((ids, tripID, isReturn))

        return stored.filter { item in
            item.isReturn == isReturn
                && (item.luggageID.map { ids.contains($0) } ?? false)
                && item.tripID == tripID
        }
    }

    func getChecklistItems(luggages ids: [UUID], tripID: UUID) async throws -> [Items] {
        getChecklistCalls.append((ids, tripID))
        return try await getItems(
            luggages: ids,
            tripID: tripID,
            isReturn: legacyReturnTripIDs.contains(tripID)
        )
    }
}
