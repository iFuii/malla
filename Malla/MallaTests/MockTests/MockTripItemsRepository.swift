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
/// `getItems(luggages:isReturn:)` filters by `luggageID` and `isReturn`, so tests can assert that
/// the repository received the right leg. `closeOutbound` mirrors the SwiftData behaviour: it does
/// nothing when a return list already exists.
final class MockTripItemsRepository: ItemsRepository, TripItemsRepository, @unchecked Sendable {

    private(set) var stored: [Items] = []
    private(set) var deletedCalls: [(ids: [UUID], luggageID: UUID)] = []
    private(set) var updatedCalls: [(id: UUID, quantity: Int)] = []
    private(set) var checkedCalls: [(id: UUID, isChecked: Bool)] = []
    private(set) var closedOutboundCalls: [[UUID]] = []
    private(set) var createdItems: [Items] = []
    private(set) var createdLuggageIDs: [UUID] = []
    private(set) var getItemsCalls: [[UUID]] = []
    private(set) var getItemsByLuggageCalls: [(ids: [UUID], isReturn: Bool)] = []
    var errorToThrow: Error?

    func seed(_ items: [Items]) {
        stored.append(contentsOf: items)
    }

    func create(_ item: Items, luggage id: UUID) async throws {
        if let errorToThrow { throw errorToThrow }

        createdItems.append(item)
        createdLuggageIDs.append(id)
        stored.append(item)
    }

    func delete(item ids: [UUID], luggage id: UUID) async throws {
        if let errorToThrow { throw errorToThrow }

        deletedCalls.append((ids, id))
        stored.removeAll { ids.contains($0.id) }
    }

    func updateQuantity(id: UUID, quantity: Int) async throws {
        if let errorToThrow { throw errorToThrow }

        updatedCalls.append((id, quantity))

        guard let index = stored.firstIndex(where: { $0.id == id }) else { return }
        stored[index].quantity = quantity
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

    func getItems(luggages ids: [UUID], isReturn: Bool) async throws -> [Items] {
        if let errorToThrow { throw errorToThrow }
        getItemsByLuggageCalls.append((ids, isReturn))

        return stored.filter { item in
            item.isReturn == isReturn && (item.luggageID.map { ids.contains($0) } ?? false)
        }
    }

    func closeOutbound(luggages ids: [UUID]) async throws {
        if let errorToThrow { throw errorToThrow }
        closedOutboundCalls.append(ids)

        guard !stored.contains(where: { $0.isReturn }) else { return }

        for item in stored where !item.isReturn {
            var copy = item
            copy.id = UUID()
            copy.isChecked = false
            copy.isReturn = true
            stored.append(copy)
        }
    }
}
