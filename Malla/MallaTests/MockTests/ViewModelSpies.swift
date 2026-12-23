//
//  ViewModelSpies.swift
//  MallaTests
//
//  Test doubles for the input boundaries used by the ViewModel and View tests.
//

import Foundation
@testable import Malla

/// Generic error stub thrown by test spies when configured to simulate failures.
enum SpyError: Error {
    case failed
}

/// Test spy for ``GetTripInputBoundary`` returning configured trips and counting invocations.
@MainActor
final class SpyGetTripUseCase: GetTripInputBoundary, GetTripListInputBoundary {
    var fullyCheckedTripIDs: Set<UUID> = []

    func getTripList() async throws -> TripListSnapshot {
        TripListSnapshot(trips: try await getTrip(), fullyCheckedTripIDs: fullyCheckedTripIDs)
    }

    var trips: [Trip]
    var error: (any Error)?
    private(set) var callCount = 0

    init(trips: [Trip] = []) {
        self.trips = trips
    }

    func getTrip() async throws -> [Trip] {
        callCount += 1
        if let error { throw error }
        return trips
    }
}

/// Test spy for ``CreateTripInputBoundary`` recording created trips.
@MainActor
final class SpyCreateTripUseCase: CreateTripInputBoundary {
    var error: (any Error)?
    private(set) var createdTrips: [Trip] = []

    func createTrip(_ trip: Trip) async throws {
        if let error { throw error }
        createdTrips.append(trip)
    }
}

/// Test spy for ``UpdateTripInputBoundary`` recording updated trips.
@MainActor
final class SpyUpdateTripUseCase: UpdateTripInputBoundary {
    var error: (any Error)?
    private(set) var updatedTrips: [Trip] = []
    private(set) var checklistReconciliations: [Bool] = []

    func updateTrip(_ trip: Trip, reconcilingChecklist: Bool, checklistEdits: ChecklistEdits?) async throws -> Trip {
        if let error { throw error }
        updatedTrips.append(trip)
        checklistReconciliations.append(reconcilingChecklist)
        return trip
    }
}

/// Removes the trip from the paired `SpyGetTripUseCase`, so a reload reflects the deletion.
@MainActor
final class SpyDeleteTripUseCase: DeleteTripInputBoundary {
    var error: (any Error)?
    private(set) var deletedIDs: [UUID] = []
    private let source: SpyGetTripUseCase

    init(source: SpyGetTripUseCase) {
        self.source = source
    }

    func deleteTrip(tripID: UUID) async throws {
        if let error { throw error }
        deletedIDs.append(tripID)
        source.trips.removeAll { $0.id == tripID }
    }
}

/// Test spy for ``SearchTripsInputBoundary`` recording search queries and returning stubbed trips.
@MainActor
final class SpySearchTripsUseCase: SearchTripsInputBoundary {
    var trips: [Trip]
    var error: (any Error)?
    private(set) var queries: [String] = []

    init(trips: [Trip] = []) {
        self.trips = trips
    }

    func searchTrips(query: String) async throws -> [Trip] {
        queries.append(query)
        if let error { throw error }
        return trips
    }
}

/// Test spy for ``GetLuggageInputBoundary`` recording lookup calls and returning stubbed luggages.
@MainActor
final class SpyGetLuggageUseCase: GetLuggageInputBoundary {
    var luggage: [Luggage]
    var error: (any Error)?
    private(set) var getAllCallCount = 0
    private(set) var requestedIDs: [UUID] = []

    init(luggage: [Luggage] = []) {
        self.luggage = luggage
    }

    func getAllLuggages() async throws -> [Luggage]? {
        getAllCallCount += 1
        if let error { throw error }
        return luggage
    }

    func getLuggage(id: UUID) async throws -> Luggage? {
        requestedIDs.append(id)
        if let error { throw error }
        return luggage.first { $0.id == id }
    }
}

/// Test spy for ``GetCitiesInputBoundary`` recording requested states and returning stubbed cities.
@MainActor
final class SpyGetCitiesUseCase: GetCitiesInputBoundary {
    var cities: [Municipality]
    var error: (any Error)?
    private(set) var requestedUFs: [UFModel] = []

    init(cities: [Municipality] = []) {
        self.cities = cities
    }

    func execute(uf: UFModel) async throws -> [Municipality] {
        requestedUFs.append(uf)
        if let error { throw error }
        return cities
    }
}

/// Test spy for ``GetTripItemInputBoundary`` filtering in-memory items by luggage, trip, and leg.
@MainActor
final class SpyGetTripItemsUseCase: GetTripItemInputBoundary {
    var items: [Items]
    var error: (any Error)?
    private(set) var calls: [(luggages: [UUID], tripID: UUID?, isReturn: Bool)] = []
    private(set) var checklistCalls: [(luggages: [UUID], tripID: UUID)] = []
    var legacyReturnTripIDs: Set<UUID> = []

    init(items: [Items] = []) {
        self.items = items
    }

    func get(luggages: [UUID], tripID: UUID?, isReturn: Bool) async throws -> [Items] {
        calls.append((luggages, tripID, isReturn))
        return try filteredItems(luggages: luggages, tripID: tripID, isReturn: isReturn)
    }

    func getChecklist(luggages: [UUID], tripID: UUID) async throws -> [Items] {
        checklistCalls.append((luggages, tripID))
        return try filteredItems(
            luggages: luggages,
            tripID: tripID,
            isReturn: legacyReturnTripIDs.contains(tripID)
        )
    }

    private func filteredItems(luggages: [UUID], tripID: UUID?, isReturn: Bool) throws -> [Items] {
        if let error { throw error }
        return items.filter { item in
            item.isReturn == isReturn
                && (item.luggageID.map { luggages.contains($0) } ?? false)
                && item.tripID == tripID
        }
    }
}

/// Test spy for ``CreateItemInputBoundary`` validating and appending items to a paired ``SpyGetTripItemsUseCase``.
@MainActor
final class SpyCreateTripItemUseCase: CreateItemInputBoundary {
    var error: (any Error)?
    private(set) var requests: [CreateItemRequest] = []
    private let source: SpyGetTripItemsUseCase?

    init(source: SpyGetTripItemsUseCase? = nil) {
        self.source = source
    }

    func execute(_ request: CreateItemRequest) async throws -> CreateItemResponse {
        requests.append(request)
        if let error { throw error }
        let trimmed = request.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw ItemsUseCaseError.emptyName }
        guard request.quantity > 0 else { throw ItemsUseCaseError.invalidQuantity }
        let item = Items(
            id: request.id,
            name: trimmed,
            quantity: request.quantity,
            size: request.size,
            isEssencial: request.isEssencial,
            isChecked: false,
            isReturn: request.isReturn,
            isCustom: request.isCustom,
            catalogID: request.catalogID,
            luggageID: request.luggageID,
            tripID: request.tripID
        )
        source?.items.append(item)
        return CreateItemResponse(
            id: item.id,
            name: item.name,
            quantity: item.quantity,
            size: item.size,
            isEssencial: item.isEssencial
        )
    }
}

/// Test spy for ``DeleteTripItemInputBoundary`` removing deleted items from a paired ``SpyGetTripItemsUseCase``.
@MainActor
final class SpyDeleteTripItemUseCase: DeleteTripItemInputBoundary {
    var error: (any Error)?
    private(set) var calls: [(itemIDs: [UUID], luggageID: UUID, tripID: UUID?)] = []
    private let source: SpyGetTripItemsUseCase?

    init(source: SpyGetTripItemsUseCase? = nil) {
        self.source = source
    }

    func deleteTripItem(itemIds: [UUID], luggage: UUID, tripID: UUID?) async throws {
        calls.append((itemIds, luggage, tripID))
        if let error { throw error }
        source?.items.removeAll { item in
            itemIds.contains(item.id)
                && item.luggageID == luggage
                && item.tripID == tripID
        }
    }
}

/// Test spy for ``UpdateTripItemQuantityInputBoundary`` updating quantities on a paired ``SpyGetTripItemsUseCase``.
@MainActor
final class SpyUpdateTripItemQuantityUseCase: UpdateTripItemQuantityInputBoundary {
    var error: (any Error)?
    private(set) var calls: [(id: UUID, quantity: Int)] = []
    private let source: SpyGetTripItemsUseCase?

    init(source: SpyGetTripItemsUseCase? = nil) {
        self.source = source
    }

    func execute(id: UUID, quantity: Int) async throws {
        calls.append((id, quantity))
        if let error { throw error }
        guard quantity > 0 else { throw ItemsUseCaseError.invalidQuantity }
        if let index = source?.items.firstIndex(where: { $0.id == id }) {
            source?.items[index].quantity = quantity
            source?.items[index].isQuantityEdited = true
        }
    }
}

/// Test spy for ``UpdateTripItemCheckedInputBoundary`` updating checked states on a paired ``SpyGetTripItemsUseCase``.
@MainActor
final class SpyUpdateTripItemCheckedUseCase: UpdateTripItemCheckedInputBoundary {
    var error: (any Error)?
    private(set) var calls: [(id: UUID, isChecked: Bool)] = []
    private let source: SpyGetTripItemsUseCase?

    init(source: SpyGetTripItemsUseCase? = nil) {
        self.source = source
    }

    var onCheckStarted: (() -> Void)?
    private(set) var resetTripIDs: [UUID] = []

    func resetChecklist(tripID: UUID) async throws {
        resetTripIDs.append(tripID)
        if let error { throw error }
        guard let source else { return }
        for index in source.items.indices where source.items[index].tripID == tripID {
            source.items[index].isChecked = false
        }
    }

    func execute(id: UUID, isChecked: Bool) async throws {
        onCheckStarted?()
        calls.append((id, isChecked))
        if let error { throw error }
        if let index = source?.items.firstIndex(where: { $0.id == id }) {
            source?.items[index].isChecked = isChecked
        }
    }
}
