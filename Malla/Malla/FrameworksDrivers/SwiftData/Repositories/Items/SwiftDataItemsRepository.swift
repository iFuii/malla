//
//  SwiftDataItemsRepository.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 30/11/26.
//

import Foundation
import SwiftData

@ModelActor
actor SwiftDataItemsRepository: ItemsRepository {
    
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
        
        luggage.items.append(model)
        try modelContext.save()
        
    }
    
    func delete(id: UUID) async throws {
        <#code#>
    }
    
    func updateQuantity(id: UUID, quantity: Int) async throws {
        <#code#>
    }
    
    func getItems() async throws -> [Item] {
        <#code#>
    }
    

    func create(_ item: Item) async throws {
      
    }
}


