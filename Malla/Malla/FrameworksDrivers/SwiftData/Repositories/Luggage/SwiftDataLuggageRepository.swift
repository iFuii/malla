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
        let model = LuggageMapper.toModel(luggage)
        modelContext.insert(model)
        try modelContext.save()
    }

    func delete(id: UUID) async throws {
        let targetId = id
        let descriptor = FetchDescriptor<LuggageModel>(
            predicate: #Predicate { $0.id == targetId }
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
            predicate: #Predicate { $0.id == targetId }
        )
        guard let luggageModel = try modelContext.fetch(descriptor).first else {
            throw LuggageError.notFound
        }
        LuggageMapper.apply(luggage, to: luggageModel)
        try modelContext.save()
    }

    func getAllLuggages() async throws -> [Luggage]? {
        let descriptor = FetchDescriptor<LuggageModel>()
        return try modelContext.fetch(descriptor).map(LuggageMapper.toEntity)
    }

    func getLuggage(id: UUID) async throws -> Luggage? {
        let targetId = id
        let descriptor = FetchDescriptor<LuggageModel>(
            predicate: #Predicate { $0.id == targetId }
        )
        guard let luggageModel = try modelContext.fetch(descriptor).first else {
            throw LuggageError.notFound
        }
        return LuggageMapper.toEntity(luggageModel)
    }
    
    
}
