//
//  ViewModelSpies.swift
//  MallaTests
//
//  Test doubles for the input boundaries used by the ViewModel and View tests.
//

import Foundation
@testable import Malla

enum SpyError: Error {
    case failed
}

@MainActor
final class SpyGetTripUseCase: GetTripInputBoudary {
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

@MainActor
final class SpyCreateTripUseCase: CreateTripInputBoundary {
    var error: (any Error)?
    private(set) var createdTrips: [Trip] = []

    func createTrip(_ trip: Trip) async throws {
        if let error { throw error }
        createdTrips.append(trip)
    }
}

@MainActor
final class SpyUpdateTripUseCase: UpdateTripInputBoundary {
    var error: (any Error)?
    private(set) var updatedTrips: [Trip] = []

    func updateTrip(_ trip: Trip) async throws -> Trip {
        if let error { throw error }
        updatedTrips.append(trip)
        return trip
    }
}

/// Removes the trip from the paired `SpyGetTripUseCase`, so a reload reflects the deletion.
@MainActor
final class SpyDeleteTripUseCase: DeleteTripInputBoudary {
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

@MainActor
final class SpyDeleteTripItemUseCase: DeleteTripItemBoundary {
    private(set) var calls: [(itemIDs: [UUID], luggageID: UUID)] = []

    func deleteTripItem(itemIds: [UUID], luggege: UUID) async throws {
        calls.append((itemIds, luggege))
    }
}
