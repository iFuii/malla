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
        let targetId = id
        let descriptor = FetchDescriptor<LuggageModel>(
            predicate: #Predicate { $0.id == targetId}
        )
        guard let luggageModel = try modelContext.fetch(descriptor).first else {
            throw LuggageError.notFound
        }
        modelContext.delete(luggageModel)
        try modelContext.save()
        
    }
    
    func updateName(luggageID: UUID, name: String) async throws {
        let targetId = luggageID
        let descriptor = FetchDescriptor<LuggageModel>(
            predicate: #Predicate { $0.id == targetId}
        )
        guard let luggageModel = try modelContext.fetch(descriptor).first else {
            throw LuggageError.notFound
        }
        luggageModel.name = name
        try modelContext.save()
    }
    
    func updateItens(luggageID: UUID, items: [PersistentIdentifier]) async throws {
        let targetId = luggageID
        
        let resolvedItems: [ItemModel] = items.compactMap { identifier in modelContext.model(for: identifier) as? ItemModel }

        
        let descriptor = FetchDescriptor<LuggageModel>(
            predicate: #Predicate { $0.id == targetId}
        )
        guard let luggageModel = try modelContext.fetch(descriptor).first else {
            throw LuggageError.notFound
        }
        luggageModel.itens = resolvedItems
        try modelContext.save()
    }
    
    func getLuggage(id: UUID) async throws -> LuggageResponse? {
        let targetId = id
        let descriptor = FetchDescriptor<LuggageModel>(
            predicate: #Predicate { $0.id == targetId}
        )
        guard let luggageModel = try modelContext.fetch(descriptor).first else {
            throw LuggageError.notFound
        }
        return LuggageResponse(id: luggageModel.id, name: luggageModel.name, liters: luggageModel.liters, occupation: luggageModel.occupation, itemsCount: luggageModel.itens.count)
    }
    
    func getItensInLuggage(luggageID: UUID) async throws -> [ItemResponse] {
        let targetId = luggageID

        
        let descriptor = FetchDescriptor<LuggageModel>(
            predicate: #Predicate { $0.id == targetId}
        )
        guard let luggageModel = try modelContext.fetch(descriptor).first else {
            throw LuggageError.notFound
        }
        return luggageModel.itens.map { item in
            ItemResponse(
                id: item.id,
                name: item.name,
                quantity: item.quantity,
                size: item.size,
                isInLuggage: item.isInLuggage,
                isEssencial: item.isEssencial
            )
        }
    }
    
    
}
