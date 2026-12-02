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

@MainActor
struct SwiftDataReminderRepositoryTests {
    
    private func makeSUT() throws -> (repository: SwiftDataReminderRepository, container: ModelContainer) {
        let schema = Schema([TripModel.self, ReminderModel.self])
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let repository = SwiftDataReminderRepository(modelContainer: container)
        return (repository, container)
    }
    
    @MainActor
    private func fetchFirstReminderID(in container: ModelContainer) throws -> UUID {
        let descriptor = FetchDescriptor<ReminderModel>()
        return try container.mainContext.fetch(descriptor).first!.id
    }
    
    @MainActor
    private func fetchFirstTripID(in container: ModelContainer) throws -> UUID {
        let descriptor = FetchDescriptor<TripModel>()
        return try container.mainContext.fetch(descriptor).first!.id
    }
    
    private func seedTrip(in container: ModelContainer) throws -> UUID {
        let trip = TripModel(
            id: UUID(),
            name: "Trip test",
            date: Date(),
            photo: Data(),
            type: .freeTime,
            itens: [ItemModel(name: "Item test", quantity: 5, isInLuggage: true, isEssencial: false)],
            duration: 10,
            ufOrigin: .ac,
            ufDestination: .al,
            origin: "origin test",
            destination: "destination test"
        )
        container.mainContext.insert(trip)
        try container.mainContext.save()
        return trip.id
    }
    

    
    private func makeReminder(tripID: UUID) -> Reminder {
        Reminder(
            id: UUID(),
            data: Date(),
            title: "Reminder Test",
            reminderDescription: "A nice and beautiful description",
            tripID: tripID
        )
    }
    
    @Test("It should be able to create a reminder")
    func create() async throws {
        let (repository, container) = try makeSUT()
        let savedTripID = try seedTrip(in: container)
        let reminder = makeReminder(tripID: savedTripID)
        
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
    
    @Test("It should throw tripNotFound when creating a reminder for a non-existent trip")
    func createWithInvalidTrip() async throws {
        let (repository, _) = try makeSUT()
        let reminder = makeReminder(tripID: UUID())
        
        await #expect(throws: ReminderError.tripNotFound) {
            try await repository.create(reminder: reminder)
        }
    }

    
}
