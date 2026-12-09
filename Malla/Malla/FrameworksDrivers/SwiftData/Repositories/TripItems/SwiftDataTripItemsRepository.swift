//
//  SwiftDataItemsRepository.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 30/11/26.
//

import Foundation
import SwiftData

@ModelActor
actor SwiftDataTripItemsRepository: TripItemsRepository {
   
    
    
    private func getLuggage(by id: UUID) throws -> TripLuggageModel {
          var descriptor = FetchDescriptor<TripLuggageModel>(
              predicate: #Predicate { $0.id == id }
          )
          descriptor.fetchLimit = 1
        
        guard let model = try modelContext.fetch(descriptor).first else {
            throw ItemsUseCaseError.notFound
          }
        
        return model
      }

    func create(_ item: Items,luggage id: UUID) async throws {
        let luggage = try getLuggage(by: id)

          let model = TripItemModel(
              id: item.id,
              name: item.name,
              quantity: item.quantity,
              size: item.size,
              isEssencial: item.isEssencial
          )

          modelContext.insert(model)
          model.luggage = luggage
          model.trip = luggage.trip
          try modelContext.save()
        
    }
    
    func delete(item ids: [UUID], luggage id: UUID) async throws {
        guard !ids.isEmpty else { throw ItemsUseCaseError.emptyIds }

           let luggage = try getLuggage(by: id)

           guard let items = luggage.items, !items.isEmpty else {
               throw ItemsUseCaseError.emptyLuggage
           }

           let target = Set(ids)
           for item in items where target.contains(item.id) {
               modelContext.delete(item)
           }

           try modelContext.save()
    }
    
    
    func updateQuantity(id: UUID, quantity: Int) async throws {
        var descriptor = FetchDescriptor<TripItemModel>(
        predicate: #Predicate { $0.id == id }
        )
            
        descriptor.fetchLimit = 1

        guard let model = try modelContext.fetch(descriptor).first else {
            throw ItemsUseCaseError.notFound
        }
        
       model.quantity = quantity
       try modelContext.save()

    }
    
    func getItems(ids: [UUID]) async throws -> [Items] {
        guard !ids.isEmpty else { return [] }

        let descriptor = FetchDescriptor<TripItemModel>(
            predicate: #Predicate { ids.contains($0.id) }
        )

        let modelos = try modelContext.fetch(descriptor)

           var resultado: [Items] = []
        for modelo in modelos {
            let item = await Items(
                   id: modelo.id,
                   name: modelo.name,
                   quantity: modelo.quantity,
                   size: modelo.size,
                   isEssencial: modelo.isEssencial
               )
               resultado.append(item)
           }

           return resultado
    }
    
    func getItems(luggage id: UUID) async throws -> [Items] {
        let luggage = try getLuggage(by: id)   // já lança ItemsUseCaseError.notFound

        return (luggage.items ?? []).map {
            Items(
                id: $0.id,
                name: $0.name,
                quantity: $0.quantity,
                size: $0.size,
                isEssencial: $0.isEssencial
            )
        }
    }}


