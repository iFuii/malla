//
//  SwiftDataTripLuggageRepository.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 07/12/26.
//

import Foundation
import SwiftData

@ModelActor
actor SwiftDataTripLuggageRepository: TripLuggageRepository{
    
    
    private static func toDomain(_ model: TripLuggageModel) throws -> TripLuggage {
           guard let trip = model.trip else {
               throw TripLuggageUseCaseError.emptyTrip
           }

           return TripLuggage(
               id: model.id,
               name: model.name,
               litersTotal: model.litersTotal,
               trip: model.trip!,
               items: model.items!
             
           )
       }
    
    
    private func fetchTrip(id: UUID) throws -> TripModel {
           let descriptor = FetchDescriptor<TripModel>(
               predicate: #Predicate { $0.id == id }
           )
        

           guard let model = try modelContext.fetch(descriptor).first else {
               throw TripLuggageUseCaseError.emptyTrip
           }

           return model
       }
    
    private func fetchLuggage(id: UUID) throws -> TripLuggageModel {
            let descriptor = FetchDescriptor<TripLuggageModel>(
                predicate: #Predicate { $0.id == id }
            )

            guard let model = try modelContext.fetch(descriptor).first else {
                throw TripLuggageUseCaseError.notFound
            }

            return model
        }

    private func fetchItems(ids: [UUID]) throws -> [TripItemModel] {
        guard !ids.isEmpty else { return [] }

        let descriptor = FetchDescriptor<TripItemModel>(
            predicate: #Predicate { ids.contains($0.id) }
        )
        let models = try modelContext.fetch(descriptor)

        let found = Set(models.map(\.id))
        if let missing = ids.first(where: { !found.contains($0) }) {
            throw TripLuggageUseCaseError.emptyItems
        }
        return models
    }
    
    
  
    func add(_ luggage: TripLuggage) async throws {
        let tripModel = try await fetchTrip(id: luggage.trip.id)
        let itemModels = try await fetchItems(ids: luggage.items.map(\.id))


           let model = TripLuggageModel(
               id: luggage.id,
               name: luggage.name,
               litersTotal: luggage.litersTotal,
               trip: tripModel,
               itens: itemModels
           )

           modelContext.insert(model)
           try modelContext.save()
    }
    
    func delete(luggageId ids: [UUID]) async throws {
        guard !ids.isEmpty else { return }

        let descriptor = FetchDescriptor<TripLuggageModel>(
            predicate: #Predicate { ids.contains($0.id) }
        )
        let models = try modelContext.fetch(descriptor)

        for model in models {
            for item in model.items ?? [] {
                modelContext.delete(item)
            }
            modelContext.delete(model)
        }

        try modelContext.save()
    }
    
    func update(_ luggage: TripLuggage) async throws {
        let model = try fetchLuggage(id: luggage.id)

        model.name = luggage.name
        model.litersTotal = luggage.litersTotal

        if await model.trip?.id != luggage.trip.id {
            model.trip = try await fetchTrip(id: luggage.trip.id)
        }

        let novos = try await fetchItems(ids: luggage.items.map(\.id))
        let novosIDs = Set(novos.map(\.id))

        for antigo in (model.items ?? []) where !novosIDs.contains(antigo.id) {
            modelContext.delete(antigo)
        }

        // amarra os que entraram
        for item in novos {
            item.luggage = model
        }
        model.items = novos

        try modelContext.save()
    }
    
    func get(luggageIDs id: UUID) async throws -> TripLuggage? {
        let descriptor = FetchDescriptor<TripLuggageModel>(
            predicate: #Predicate { $0.id == id }
        )

        guard let model = try modelContext.fetch(descriptor).first else {
            return nil
        }

        guard let trip = model.trip else {
            throw TripLuggageUseCaseError.emptyTrip
        }

        return await TripLuggage(
            id: model.id,
            name: model.name,
            litersTotal: model.litersTotal,
            trip: trip,
            items: model.items ?? []
        )
    }
    
  
}
