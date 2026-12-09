//
//  TripLuggageMock.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 07/12/26.
//

import Foundation
import SwiftData
import Testing
@testable import Malla

/// Test helper configuring an in-memory ``SwiftDataTripLuggageRepository`` and seeding trip-luggage records.
final class TripLuggageMock {

    func makeSUT() throws -> (repository: SwiftDataTripLuggageRepository, container: ModelContainer) {
        let schema = Schema([TripLuggageModel.self, TripItemModel.self, TripModel.self])
        let configuration = ModelConfiguration(
            "TripLuggageMock-\(UUID().uuidString)",
            schema: schema,
            isStoredInMemoryOnly: true
        )
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let repository = SwiftDataTripLuggageRepository(modelContainer: container)
        return (repository, container)
    }

    @MainActor
    @discardableResult
    func seedTrip(in container: ModelContainer) throws -> TripModel {
        let trip = TripModel(
            id: UUID(),
            name: "Trip test",
            date: Date(),
            UFPicture: UFModel.ac,
            type: .freeTime,
            duration: 10,
            ufOrigin: .ac,
            ufDestination: .al,
            origin: "origin test",
            destination: "destination test"
        )
        container.mainContext.insert(trip)
        try container.mainContext.save()
        return trip
    }

    @MainActor
    @discardableResult
    func seedItem(
        in container: ModelContainer,
        name: String = "Escova de dentes",
        quantity: Int = 1
    ) throws -> TripItemModel {
        let model = TripItemModel(
            id: UUID(),
            name: name,
            quantity: quantity,
            size: nil,
            isEssencial: false
        )
        container.mainContext.insert(model)
        try container.mainContext.save()
        return model
    }

    @MainActor
    @discardableResult
    func seedLuggage(
        in container: ModelContainer,
        trip: TripModel?,
        itens: [TripItemModel] = []
    ) throws -> TripLuggageModel {
        let model = TripLuggageModel(
            id: UUID(),
            name: "Mala de bordo",
            litersTotal: .s,
            trip: trip,
            itens: itens
        )
        container.mainContext.insert(model)
        try container.mainContext.save()
        return model
    }

    @MainActor
    func fetchLuggage(id: UUID, in container: ModelContainer) throws -> TripLuggageModel? {
        var descriptor = FetchDescriptor<TripLuggageModel>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1
        return try container.mainContext.fetch(descriptor).first
    }

    @MainActor
    func fetchItem(id: UUID, in container: ModelContainer) throws -> TripItemModel? {
        var descriptor = FetchDescriptor<TripItemModel>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1
        return try container.mainContext.fetch(descriptor).first
    }

    func makeLuggage(
        id: UUID = UUID(),
        name: String = "Mala de bordo",
        tripID: UUID,
        items: [Items] = []
    ) -> TripLuggage {
        TripLuggage(id: id, name: name, litersTotal: .s, tripID: tripID, items: items)
    }

    func makeDomainItem(from model: TripItemModel) -> Items {
        TripItemMapper.toEntity(model)
    }
}
