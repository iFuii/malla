//
//  TripItemMock.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 02/12/26.
//

import Foundation
import SwiftData
import Testing
@testable import Malla

/// Test helper configuring an in-memory ``SwiftDataTripItemsRepository`` and seeding trip-item records.
final class TripItemMock {

    func makeSUT() throws -> (repository: SwiftDataTripItemsRepository, container: ModelContainer) {
        let schema = Schema([
            TripItemModel.self,
            TripLuggageModel.self,
            LuggageModel.self,
            TripModel.self,
            ReminderModel.self
        ])
        let configuration = ModelConfiguration(
            "TripItemMock-\(UUID().uuidString)",
            schema: schema,
            isStoredInMemoryOnly: true
        )
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let repository = SwiftDataTripItemsRepository(modelContainer: container)
        return (repository, container)
    }

    @MainActor
    @discardableResult
    func seedTrip(in container: ModelContainer, name: String = "Viagem Teste") throws -> TripModel {
        let trip = TripModel(
            id: UUID(),
            name: name,
            date: Date(),
            UFPicture: .ac,
            type: .freeTime,
            duration: 5,
            ufOrigin: .sp,
            ufDestination: .rj,
            origin: "São Paulo",
            destination: "Rio de Janeiro"
        )
        container.mainContext.insert(trip)
        try container.mainContext.save()
        return trip
    }

    @MainActor
    @discardableResult
    func seedLuggage(
        in container: ModelContainer,
        name: String = "Mala de bordo",
        trip: TripModel? = nil
    ) throws -> UUID {
        let model = TripLuggageModel(
            id: UUID(),
            name: name,
            litersTotal: .s,
            trip: trip,
            itens: []
        )
        container.mainContext.insert(model)
        try container.mainContext.save()
        return model.id
    }

    @MainActor
    @discardableResult
    func seedRegisteredLuggage(
        in container: ModelContainer,
        name: String = "Mala Registrada",
        liters: LitersModel = .m
    ) throws -> UUID {
        let model = LuggageModel(
            id: UUID(),
            name: name,
            liters: liters,
            occupation: 0,
            type: .rodinhas
        )
        container.mainContext.insert(model)
        try container.mainContext.save()
        return model.id
    }

    @MainActor
    @discardableResult
    func seedItem(
        in container: ModelContainer,
        luggageID: UUID,
        name: String = "Escova de dentes",
        quantity: Int = 1,
        size: Double? = nil,
        isEssencial: Bool = false,
        isChecked: Bool = false,
        isReturn: Bool = false,
        isCustom: Bool = false,
        tripID: UUID? = nil
    ) throws -> Items {
        let luggage = try fetchLuggage(id: luggageID, in: container)
        let resolvedTripID = tripID ?? luggage.trip?.id

        let model = TripItemModel(
            id: UUID(),
            name: name,
            quantity: quantity,
            size: size,
            isEssencial: isEssencial,
            isChecked: isChecked,
            isReturn: isReturn,
            isCustom: isCustom,
            tripID: resolvedTripID
        )
        model.luggage = luggage
        model.trip = luggage.trip

        container.mainContext.insert(model)
        try container.mainContext.save()

        return Items(
            id: model.id,
            name: model.name,
            quantity: model.quantity,
            size: model.size,
            isEssencial: model.isEssencial,
            isChecked: model.isChecked,
            isReturn: model.isReturn,
            isCustom: model.isCustom,
            isQuantityEdited: model.isQuantityEdited,
            luggageID: luggageID,
            tripID: resolvedTripID
        )
    }

    @MainActor
    func fetchItemModel(id: UUID, in container: ModelContainer) throws -> TripItemModel? {
        var descriptor = FetchDescriptor<TripItemModel>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1
        return try container.mainContext.fetch(descriptor).first
    }

    @MainActor
    func fetchAllItemModels(in container: ModelContainer) throws -> [TripItemModel] {
        let descriptor = FetchDescriptor<TripItemModel>()
        return try container.mainContext.fetch(descriptor)
    }

    @MainActor
    func fetchFirstItemID(in container: ModelContainer) throws -> UUID {
        var descriptor = FetchDescriptor<TripItemModel>()
        descriptor.fetchLimit = 1

        guard let model = try container.mainContext.fetch(descriptor).first else {
            throw ItemsUseCaseError.notFound
        }
        return model.id
    }

    @MainActor
    func fetchLuggage(id: UUID, in container: ModelContainer) throws -> TripLuggageModel {
        var descriptor = FetchDescriptor<TripLuggageModel>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1

        guard let model = try container.mainContext.fetch(descriptor).first else {
            throw ItemsUseCaseError.notFound
        }
        return model
    }

    func makeItem(
        id: UUID = UUID(),
        name: String = "Escova de dentes",
        quantity: Int = 1,
        size: Double? = nil,
        isEssencial: Bool = false,
        isChecked: Bool = false,
        isReturn: Bool = false,
        isCustom: Bool = false,
        luggageID: UUID? = nil,
        tripID: UUID? = nil
    ) -> Items {
        Items(
            id: id,
            name: name,
            quantity: quantity,
            size: size,
            isEssencial: isEssencial,
            isChecked: isChecked,
            isReturn: isReturn,
            isCustom: isCustom,
            luggageID: luggageID,
            tripID: tripID
        )
    }
}
