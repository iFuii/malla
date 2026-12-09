//
//  TripMock.swift
//  MallaTests
//
//  Created by Julio Sampaio on 02/12/26.
//

import Foundation
import SwiftData
import Testing

@testable import Malla

/// Test helper configuring an in-memory ``SwiftDataReminderRepository`` with trip and reminder schemas.
public class TripMock {
    func makeSUT() throws -> (repository: SwiftDataReminderRepository, container: ModelContainer) {
        let schema = Schema([TripModel.self, ReminderModel.self])
        let configuration = ModelConfiguration(
            "TripMock-\(UUID().uuidString)",
            schema: schema,
            isStoredInMemoryOnly: true
        )
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let repository = SwiftDataReminderRepository(modelContainer: container)
        return (repository, container)
    }
    
    @MainActor
    func fetchFirstReminderID(in container: ModelContainer) throws -> UUID {
        let descriptor = FetchDescriptor<ReminderModel>()
        return try container.mainContext.fetch(descriptor).first!.id
    }
    
    @MainActor
    func fetchFirstTripID(in container: ModelContainer) throws -> UUID {
        let descriptor = FetchDescriptor<TripModel>()
        return try container.mainContext.fetch(descriptor).first!.id
    }
    
    @MainActor @discardableResult
    func seedTrip(in container: ModelContainer) throws -> UUID {
        let trip = TripModel(
            id: UUID(),
            name: "Trip test",
            date: Date(),
            UFPicture: UFModel.ac,
            type: .freeTime,
//            itens: [ItemModel(name: "Item test", quantity: 5, isEssencial: false)],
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
    
    
    
    func makeReminder(tripID: UUID) -> Reminder {
        Reminder(
            id: UUID(),
            date: Date(),
            time: .now,
            title: "Reminder Test",
            reminderDescription: "A nice and beautiful description",
            tripID: tripID
        )
    }

}

