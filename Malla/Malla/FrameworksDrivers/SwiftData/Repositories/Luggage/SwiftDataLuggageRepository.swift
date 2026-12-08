//
//  SwiftDataLuggageRepository.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 30/11/26.
//
import Foundation
import SwiftData

/// A SwiftData-backed implementation of ``LuggageRepository``.
///
/// Annotated with `@ModelActor` so all database reads, writes, and mappings between
/// ``Luggage`` and ``LuggageModel`` execute safely off the main thread.
@ModelActor
actor SwiftDataLuggageRepository: LuggageRepository {
    
    func add(_ luggage: Luggage) async throws {
            
            let model = LuggageModel(
                id: luggage.id,
                name: luggage.name,
                liters: luggage.liters,
                occupation: luggage.occupation,
                type: luggage.type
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
    
    func update(_ luggage: Luggage) async throws {
        let targetId = luggage.id
        let descriptor = FetchDescriptor<LuggageModel>(
            predicate: #Predicate { $0.id == targetId}
        )
        guard let luggageModel = try modelContext.fetch(descriptor).first else {
            throw LuggageError.notFound
        }
        luggageModel.name = luggage.name
        luggageModel.liters = luggage.liters
        luggageModel.occupation = luggage.occupation
        luggageModel.typeRawValue = luggage.type.rawValue
        
        try modelContext.save()
    }
    
    
    func getAllLuggages() async throws -> [Luggage]? {
        let descriptor = FetchDescriptor<LuggageModel>()
        let fetchedLuggages = try modelContext.fetch(descriptor)
        
        let luggages: [Luggage] = fetchedLuggages.map{ model in
            Luggage(id: model.id, name: model.name, liters: model.liters, occupation: model.occupation,
                    type: LuggageType(rawValue: model.typeRawValue ?? "") ?? .rodinhas)
        }
        
        return luggages
    }
    
    func getLuggage(id: UUID) async throws -> Luggage? {
        let targetId = id
        let descriptor = FetchDescriptor<LuggageModel>(
            predicate: #Predicate { $0.id == targetId}
        )
        let luggageModel = try modelContext.fetch(descriptor).first
        
        guard let luggage = luggageModel.map({
            Luggage(id: $0.id, name: $0.name, liters: $0.liters, occupation: $0.occupation,
                    type: LuggageType(rawValue: $0.typeRawValue ?? "") ?? .rodinhas)
        })else{
            throw LuggageError.notFound
        }
        return luggage
    }
    
    
}
