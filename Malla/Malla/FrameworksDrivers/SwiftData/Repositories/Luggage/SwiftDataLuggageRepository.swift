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
    
    /// Persists a new ``Luggage`` record in SwiftData.
    ///
    /// - Parameter luggage: The domain luggage entity to insert.
    func add(_ luggage: Luggage) async throws {
        let model = LuggageMapper.toModel(luggage)
        modelContext.insert(model)
        try modelContext.save()
    }
    
    /// Deletes the persisted ``LuggageModel`` matching `id`.
    ///
    /// - Parameter id: Unique identifier of the luggage to remove.
    /// - Throws: ``LuggageError/notFound`` when no matching record exists.
    func delete(id: UUID) async throws {
        let targetId = id
        let descriptor = FetchDescriptor<LuggageModel>(
            predicate: #Predicate { $0.id == targetId }
        )
        guard let luggageModel = try modelContext.fetch(descriptor).first else {
            throw LuggageError.notFound
        }
        
        let tripDescriptor = FetchDescriptor<TripModel>()
        let trips = try modelContext.fetch(tripDescriptor)
        
        let affectedTrips = trips.filter { trip in
            trip.luggage?.contains(targetId) == true
        }
        let storage = ChecklistStorage(modelContext: modelContext)
        let activeRows = try storage.activeChecklistRows(for: affectedTrips)
        do {
            for trip in affectedTrips {
                _ = try storage.resolveChecklistSource(for: trip)
                let tripItems = activeRows[trip.id] ?? []
                let hasRecoverableItems = tripItems.contains { item in
                    item.luggage?.id == targetId
                }
                if hasRecoverableItems {
                    trip.lastDeletedLuggageID = targetId
                    trip.lastDeletedLuggageName = luggageModel.name
                }
                trip.luggage?.removeAll { $0 == targetId }
                if trip.luggage?.isEmpty == true {
                    trip.isChecklistManuallyCompleted = false
                }
            }
            
            modelContext.delete(luggageModel)
            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw error
        }
    }
    
    /// Updates an existing persisted ``LuggageModel`` with fields from `luggage`.
    ///
    /// - Parameter luggage: Updated domain luggage value.
    /// - Throws: ``LuggageError/notFound`` when no matching record exists.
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
    
    /// Returns all persisted ``Luggage`` entities from SwiftData.
    func getAllLuggages() async throws -> [Luggage]? {
        let descriptor = FetchDescriptor<LuggageModel>()
        return try modelContext.fetch(descriptor).map(LuggageMapper.toEntity)
    }
    
    /// Fetches a single persisted ``Luggage`` entity by identifier.
    ///
    /// - Parameter id: Unique luggage identifier.
    /// - Throws: ``LuggageError/notFound`` when no matching record exists.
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
