//
//  ReminderUseCaseMocks.swift
//  MallaTests
//

import Foundation
@testable import Malla

/// In-memory ``ReminderRepository`` test double for reminder use case unit tests.
final class ReminderUseCaseMocks: ReminderRepository {
    var createdReminders: [Reminder] = []
    var updatedReminders: [Reminder] = []
    var deletedIDs: [UUID] = []
    var errorToThrow: Error?
    
    func setError(_ error: Error?) {
        self.errorToThrow = error
    }
    
    func create(reminder: Reminder) async throws -> Reminder {
        if let errorToThrow { throw errorToThrow }
        createdReminders.append(reminder)
        return reminder
    }
    
    func update(reminder: Reminder) async throws -> Reminder {
        if let errorToThrow { throw errorToThrow }
        updatedReminders.append(reminder)
        return reminder
    }
    
    func delete(id: UUID) async throws {
        if let errorToThrow { throw errorToThrow }
        deletedIDs.append(id)
    }
}

/// In-memory ``TripRepository`` test double used by reminder use case tests.
final class MockTripRepository: TripRepository {
    var trips: [Trip] = []
    var errorToThrow: Error?
    
    func setTrips(_ trips: [Trip]) {
        self.trips = trips
    }
    
    func create(_ trip: Trip) async throws {
        if let errorToThrow { throw errorToThrow }
        trips.append(trip)
    }
    
    func delete(tripID: UUID) async throws {
        if let errorToThrow { throw errorToThrow }
        trips.removeAll { $0.id == tripID }
    }
    
    func update(_ trip: Trip, reconcilingChecklist: Bool, checklistEdits: ChecklistEdits?) async throws -> Trip {
        if let errorToThrow { throw errorToThrow }
        return trip
    }
    
    func getTripList() async throws -> TripListSnapshot {
        TripListSnapshot(trips: try await get(), fullyCheckedTripIDs: [])
    }

    func get() async throws -> [Trip] {
        if let errorToThrow { throw errorToThrow }
        return trips
    }
}
