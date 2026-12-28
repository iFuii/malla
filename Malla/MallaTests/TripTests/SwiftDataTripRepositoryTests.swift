//
//  SwiftDataTripRepositoryTests.swift
//  MallaTests
//
//  Created by Julio Sampaio on 07/12/26.
//

import Foundation
import SwiftData
import Testing
@testable import Malla

/// Integration tests for ``SwiftDataTripRepository`` using an in-memory SwiftData container.
@MainActor
struct SwiftDataTripRepositoryTests {
    
    private func makeSUT() throws -> (repository: SwiftDataTripRepository, container: ModelContainer) {
        let schema = Schema([TripModel.self, ReminderModel.self])
        let config = ModelConfiguration(
            "SwiftDataTripRepositoryTests-\(UUID().uuidString)",
            schema: schema,
            isStoredInMemoryOnly: true
        )
        let container = try ModelContainer(for: schema, configurations: [config])
        let repository = SwiftDataTripRepository(modelContainer: container)
        return (repository, container)
    }
    
    private func makeTrip(
        name: String = "Maceio trip",
        date: Date = Calendar.current.date(byAdding: .day, value: 5, to: .now)!,
        ufPicture: UFModel = .al,
        type: TripType = .freeTime,
        duration: Int = 7,
        recurrence: RecurrenceModel? = nil,
        ufOrigin: UFModel = .ac,
        ufDestination: UFModel = .al,
        origin: String = "Rio Branco",
        destination: String = "Maceió"
    ) -> Trip {
        Trip(
            name: name,
            date: date,
            ufPicture: ufPicture,
            type: type,
            duration: duration,
            recurrence: recurrence,
            ufOrigin: ufOrigin,
            ufDestination: ufDestination,
            origin: origin,
            destination: destination
        )
    }
    
    @Test("It should persist the last deleted luggage information")
    func lastDeletedLuggagePersists() async throws {
        let (repository, container) = try makeSUT()
        let context = ModelContext(container)

        let model = TripMapper.toModel(makeTrip())
        let luggageID = UUID()
        
        model.lastDeletedLuggageID = luggageID
        model.lastDeletedLuggageName = "Mala Azul"

        context.insert(model)
        try context.save()
        
        let trips = try await repository.get()
        let savedTrip = try #require(trips.first)
        
        #expect(savedTrip.lastDeletedLuggageID == luggageID)
        #expect(savedTrip.lastDeletedLuggageName == "Mala Azul")
    }
    
    @Test("The reminder switch survives a reload and older trips infer it from saved reminders")
    func remindersEnabledPersists() async throws {
        let (repository, container) = try makeSUT()
        var trip = makeTrip()
        trip.reminders = [Reminder(id: UUID(), date: trip.date, time: trip.date, title: "Passaporte",
                                   reminderDescription: "", tripID: trip.id, offset: .oneDay)]
        trip.remindersEnabled = false
        try await repository.create(trip)

        let model = try #require(ModelContext(container).fetch(FetchDescriptor<TripModel>()).first)
        let paused = TripMapper.toEntity(model)
        #expect(!paused.remindersEnabled)
        #expect(paused.reminders.first?.title == "Passaporte")
        model.remindersEnabled = nil
        #expect(TripMapper.toEntity(model).remindersEnabled)

        trip.remindersEnabled = true
        _ = try await repository.update(trip)
        let reader = SwiftDataTripRepository(modelContainer: container)
        let reloaded = try #require(try await reader.get().first)
        #expect(reloaded.activeReminders.first?.id == trip.reminders.first?.id)
    }

    @Test("It should be able to create a trip")
    func create() async throws {
        let (repository, container) = try makeSUT()
        let trip = makeTrip()
        
        try await repository.create(trip)
        
        let verificationContext = container.mainContext
        let targetID = trip.id
        let descriptor = FetchDescriptor<TripModel>(
            predicate: #Predicate { $0.id == targetID }
        )
        
        let savedModel = try #require(try verificationContext.fetch(descriptor).first)
        
        #expect(savedModel.id == trip.id)
        #expect(savedModel.name == "Maceio trip")
        #expect(savedModel.date == trip.date)
        #expect(savedModel.UFPicture == .al)
        #expect(savedModel.type == .freeTime)
        #expect(savedModel.duration == 7)
        #expect(savedModel.recurrence == .none)
        #expect(savedModel.ufOrigin == .ac)
        #expect(savedModel.ufDestination == .al)
        #expect(savedModel.origin == "Rio Branco")
        #expect(savedModel.destination == "Maceió")
    }
    
    
    @Test("It should return all saved trips sorted by date ascending")
    func get() async throws {
        let (repository, _) = try makeSUT()
        let laterDate = Calendar.current.date(byAdding: .day, value: 10, to: .now)!
        let earlierDate = Calendar.current.date(byAdding: .day, value: 2, to: .now)!
        
        let secondTrip = makeTrip(name: "Second trip", date: laterDate)
        let firstTrip = makeTrip(name: "Maceio trip", date: earlierDate)
        
        try await repository.create(firstTrip)
        try await repository.create(secondTrip)

        let fetchedTrips = try await repository.get()
        
        #expect(fetchedTrips.count == 2)
        #expect(fetchedTrips[0].id == firstTrip.id)
        #expect(fetchedTrips[0].name == "Maceio trip")
        #expect(fetchedTrips[1].id == secondTrip.id)
        #expect(fetchedTrips[1].name == "Second trip")
    }
    
    @Test("It should return an empty array when there are no trips")
    func getWhenEmpty() async throws {
        let (repository, _) = try makeSUT()
        
        let fetchedTrips = try await repository.get()
        
        #expect(fetchedTrips.isEmpty)
    }
    
    
    @Test("It should be able to update an existing trip")
    func update() async throws {
        let (repository, container) = try makeSUT()
        let originalTrip = makeTrip()
        try await repository.create(originalTrip)
        
        let newDate = Calendar.current.date(byAdding: .day, value: 15, to: .now)!
        let editedTrip = Trip(
            id: originalTrip.id,
            name: "Viagem Atualizada",
            date: newDate,
            ufPicture: .rj,
            type: .freeTime,
            duration: 3,
            recurrence: .none,
            ufOrigin: .sp,
            ufDestination: .rj,
            origin: "São Paulo",
            destination: "Rio de Janeiro"
        )
        
        let updatedTrip = try await repository.update(editedTrip)
        
        let verificationContext = container.mainContext
        let targetID = originalTrip.id
        let descriptor = FetchDescriptor<TripModel>(
            predicate: #Predicate { $0.id == targetID }
        )
        
        let savedModel = try #require(try verificationContext.fetch(descriptor).first)
        
        #expect(updatedTrip.id == originalTrip.id)
        #expect(updatedTrip.name == "Viagem Atualizada")
        #expect(updatedTrip.destination == "Rio de Janeiro")
        
        #expect(savedModel.name == "Viagem Atualizada")
        #expect(savedModel.date == newDate)
        #expect(savedModel.UFPicture == .rj)
        #expect(savedModel.type == .freeTime)
        #expect(savedModel.duration == 3)
        #expect(savedModel.ufDestination == .rj)
        #expect(savedModel.destination == "Rio de Janeiro")
    }
    
    @Test("It should throw notFound when updating a non-existent trip")
    func updateWithInvalidID() async throws {
        let (repository, _) = try makeSUT()
        let nonExistentTrip = makeTrip()
        
        await #expect(throws: TripError.notFound) {
            try await repository.update(nonExistentTrip)
        }
    }
    
    
    @Test("It should be able to delete a trip")
    func delete() async throws {
        let (repository, container) = try makeSUT()
        let trip = makeTrip()
        try await repository.create(trip)
        
        try await repository.delete(tripID: trip.id)
        
        let verificationContext = container.mainContext
        let targetID = trip.id
        let descriptor = FetchDescriptor<TripModel>(
            predicate: #Predicate { $0.id == targetID }
        )
        
        let remainingTrips = try verificationContext.fetch(descriptor)
        #expect(remainingTrips.isEmpty)
    }
    
    @Test("It should throw notFound when deleting a non-existent trip")
    func deleteWithInvalidID() async throws {
        let (repository, _) = try makeSUT()
        
        await #expect(throws: TripError.notFound) {
            try await repository.delete(tripID: UUID())
        }
    }
}
