//
//  MockTripItemsRepository.swift
//  MallaTests
//
//  Created by Pedro Monge Silveira on 03/12/26.
//

import Foundation
@testable import Malla

final class MockTripItemsRepository: ItemsRepository, TripItemsRepository, @unchecked Sendable {
    private(set) var stored: [Items] = []
    private(set) var deletedCalls: [(ids: [UUID], luggageID: UUID)] = []
    private(set) var updatedCalls: [(id: UUID, quantity: Int)] = []
    private(set) var createdItems: [Items] = []
    private(set) var createdLuggageIDs: [UUID] = []
    private(set) var getItemsCalls: [[UUID]] = []
    private(set) var getItemsByLuggageCalls: [UUID] = []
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

    func getItems(ids: [UUID]) async throws -> [Items] {
        if let errorToThrow { throw errorToThrow }
        getItemsCalls.append(ids)
        return stored.filter { ids.contains($0.id) }
    }

    func getItems(luggage id: UUID) async throws -> [Items] {
        if let errorToThrow { throw errorToThrow }
        getItemsByLuggageCalls.append(id)
        return stored
    }
}
