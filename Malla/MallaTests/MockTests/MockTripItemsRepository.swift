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
/// `getItems(luggages:tripID:isReturn:)`, `delete(item:luggage:tripID:)`, and
/// `closeOutbound(luggages:tripID:)` enforce `tripID` scoping so tests verify per-trip isolation.
final class MockTripItemsRepository: TripItemsRepository, @unchecked Sendable {

    private(set) var stored: [Items] = []
    private(set) var deletedCalls: [(ids: [UUID], luggageID: UUID, tripID: UUID?)] = []
    private(set) var updatedCalls: [(id: UUID, quantity: Int)] = []
    private(set) var checkedCalls: [(id: UUID, isChecked: Bool)] = []
    private(set) var closedOutboundCalls: [(luggages: [UUID], tripID: UUID?)] = []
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

    func closeOutbound(luggages ids: [UUID], tripID: UUID?) async throws {
        if let errorToThrow { throw errorToThrow }
        closedOutboundCalls.append((ids, tripID))

        let scoped = stored.filter { item in
            (item.luggageID.map { ids.contains($0) } ?? false)
                && item.tripID == tripID
        }
        guard !scoped.contains(where: { $0.isReturn }) else { return }

        for item in scoped where !item.isReturn {
            var copy = item
            copy.id = UUID()
            copy.isChecked = false
            copy.isReturn = true
            stored.append(copy)
        }
    }
}
