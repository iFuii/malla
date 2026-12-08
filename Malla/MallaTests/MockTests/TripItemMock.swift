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

final class TripItemMock {

    func makeSUT() throws -> (repository: SwiftDataTripItemsRepository, container: ModelContainer) {
        let schema = Schema([
            TripItemModel.self,
            TripLuggageModel.self,
            TripModel.self
        ])
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let repository = SwiftDataTripItemsRepository(modelContainer: container)
        return (repository, container)
    }

    @MainActor
    @discardableResult
    func seedLuggage(in container: ModelContainer) throws -> UUID {
        let model = TripLuggageModel(
            id: UUID(),
            name: "Mala de bordo",
            litersTotal: .s,
            trip: nil,
            itens: []
            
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
        quantity: Int = 1
    ) throws -> Items {
        let luggage = try fetchLuggage(id: luggageID, in: container)

        let model = TripItemModel(
            id: UUID(),
            name: name,
            quantity: quantity,
            size: nil,
            isEssencial: false
        )
        model.luggage = luggage

        container.mainContext.insert(model)
        try container.mainContext.save()

        return Items(
            id: model.id,
            name: model.name,
            quantity: model.quantity,
            size: model.size,
            isEssencial: model.isEssencial
        )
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
        name: String = "Escova de dentes",
        quantity: Int = 1,
        isEssencial: Bool = false
    ) -> Items {
        Items(id: UUID(), name: name, quantity: quantity, size: nil, isEssencial: isEssencial)
    }
}
