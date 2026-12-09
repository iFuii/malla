//
//  LuggageMock.swift
//  MallaTests
//
//  Created by Julio Sampaio on 02/12/26.
//

import Foundation
import Testing
import SwiftData
@testable import Malla

/// Test helper building an in-memory ``SwiftDataLuggageRepository`` and seeding ``Luggage`` records.
final class LuggageMock {
    func makeSUT() throws -> (repository: SwiftDataLuggageRepository, container: ModelContainer) {
        // [ALTERADO] `delete` do repositório agora também limpa referências em `TripModel`; o schema
        // de teste precisa conhecer esses models (Trip ↔ Reminder são relacionados).
        let schema = Schema([LuggageModel.self, TripModel.self, ReminderModel.self])
        let configuration = ModelConfiguration(
            "LuggageMock-\(UUID().uuidString)",
            schema: schema,
            isStoredInMemoryOnly: true
        )
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let repository = SwiftDataLuggageRepository(modelContainer: container)
        return (repository, container)
    }
    
    @MainActor
    func fetchFirstLuggageID(in container: ModelContainer) throws -> UUID {
        let descriptor = FetchDescriptor<LuggageModel>()
        return try container.mainContext.fetch(descriptor).first!.id
    }
    
    @MainActor @discardableResult
    func seedLuggage(in container: ModelContainer) throws -> Luggage {
        let luggageModel = LuggageModel(
            id: UUID(),
            name: "Small Luggage",
            liters: .s,
            occupation: 2.0
        )
        
        let luggageEntity = Luggage(
            id: UUID(),
            name: "Small Luggage",
            liters: .s,
            occupation: 2.0
        )
        
        container.mainContext.insert(luggageModel)
        try container.mainContext.save()
        return luggageEntity
    }
    
}
