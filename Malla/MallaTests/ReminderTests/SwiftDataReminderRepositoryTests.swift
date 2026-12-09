//
//  SwiftDataReminderRepositoryTests.swift
//  MallaTests
//
//  Created by Julio Sampaio on 01/12/26.
//

import Foundation
import SwiftData
import Testing
@testable import Malla

/// Integration tests for ``SwiftDataReminderRepository`` using an in-memory SwiftData store.
@MainActor
struct SwiftDataReminderRepositoryTests {
    
    private let tripMock = TripMock()
    
    @Test("It should be able to create a reminder")
    func create() async throws {
        let (repository, container) = try tripMock.makeSUT()
        let savedTripID = try tripMock.seedTrip(in: container)
        let reminder = tripMock.makeReminder(tripID: savedTripID)
        
        let createdReminder = try await repository.create(reminder: reminder)
        
        let verificationContext = ModelContext(container)
        
        let reminderID = createdReminder.id
        let descriptor = FetchDescriptor<ReminderModel>(
            predicate: #Predicate { $0.id == reminderID }
        )
        
        let savedModel = try #require(try verificationContext.fetch(descriptor).first)
        
        #expect(createdReminder.title == "Reminder Test")
        #expect(savedModel.title == "Reminder Test")
        #expect(savedModel.reminderDescription == "A nice and beautiful description")
        #expect(savedModel.trip.id == savedTripID)
        #expect(savedModel.trip.reminders?.count == 1)
    }
    
    @Test("It should be able to update a reminder")
    func update() async throws {
        let (repository, container) = try tripMock.makeSUT()
        let savedTripID = try tripMock.seedTrip(in: container)
        var reminder = tripMock.makeReminder(tripID: savedTripID)
        reminder.title = "Updated Reminder Title"
        
        let updatedReminder = try await repository.create(reminder: reminder)
        
        #expect(updatedReminder.title == "Updated Reminder Title")
        #expect(updatedReminder.reminderDescription == "A nice and beautiful description")
        #expect(updatedReminder.tripID == savedTripID)
        
    }
    
    
    @Test("It should be able to delete a reminder")
    func delete() async throws {
        let (repository, container) = try tripMock.makeSUT()
        let savedTripID = try tripMock.seedTrip(in: container)
        let reminder = tripMock.makeReminder(tripID: savedTripID)
        let createdReminder = try await repository.create(reminder: reminder)
        
        try await repository.delete(id: createdReminder.id)
        
        let verificationContext = ModelContext(container)
        let reminderID = createdReminder.id
        let descriptor = FetchDescriptor<ReminderModel>(
            predicate: #Predicate { $0.id == reminderID }
        )
        
        let remainingReminders = try verificationContext.fetch(descriptor)
        #expect(remainingReminders.isEmpty)
    }
    
    
    @Test("It should throw tripNotFound when creating a reminder for a non-existent trip")
    func createWithInvalidTrip() async throws {
        let (repository, _) = try tripMock.makeSUT()
        let reminder = tripMock.makeReminder(tripID: UUID())
        
        await #expect(throws: ReminderError.tripNotFound) {
            try await repository.create(reminder: reminder)
        }
    }

    
}
