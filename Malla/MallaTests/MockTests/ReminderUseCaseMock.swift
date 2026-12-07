//
//  ReminderUseCaseMocks.swift
//  MallaTests
//

import Foundation
@testable import Malla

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
    
    func update(_ trip: Trip) async throws -> Trip {
        if let errorToThrow { throw errorToThrow }
        return trip
    }
    
    func get() async throws -> [Trip] {
        if let errorToThrow { throw errorToThrow }
        return trips
    }
}
