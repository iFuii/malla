//
//  SwiftDataLuggageRepository.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 30/11/26.
//
import Foundation
import SwiftData

@ModelActor
actor SwiftDataLuggageRepository: LuggageRepository {
    func add(_ luggage: Luggage, ads: [PersistentIdentifier]) async throws {
        
        let resolvedItems: [ItemModel] = ads.compactMap { identifier in modelContext.model(for: identifier) as? ItemModel }
        
        
        let model = LuggageModel(
            name: luggage.name,
            liters: luggage.liters,
            occupation: luggage.occupation,
            itens: resolvedItems
        )
        
        modelContext.insert(model)
        try modelContext.save()
        
    }
    
    func delete(id: UUID) async throws {
        <#code#>
    }
    
    func updateName(luggageID: UUID, name: String) async throws {
        <#code#>
    }
    
    func updateItens(luggageID: UUID, itens: [LuggageItems]) async throws {
        <#code#>
    }
    
    func getLuggage(id: UUID) async throws -> Luggage? {
        <#code#>
    }
    
    func getItensInLuggage(luggageID: UUID) async throws -> [LuggageItems] {
        <#code#>
    }
    
    
}
