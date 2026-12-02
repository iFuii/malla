//
//  SwiftDataLuggageRepositoryTests.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 01/12/26.
//
import Foundation
import SwiftData
import Testing
@testable import Malla

@MainActor
struct SwiftDataLuggageRepositoryTests {
    
    private func makeSUT() throws -> (repository: SwiftDataLuggageRepository, container: ModelContainer) {
        let schema = Schema([LuggageModel.self])
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let repository = SwiftDataLuggageRepository(modelContainer: container)
        return (repository, container)
    }
    
    
    let luggage = Luggage(id: UUID(), name: "Mala de Bordo", liters: .s, occupation: 2.0)
    
    @MainActor
    private func fetchFirstLuggageID(in container: ModelContainer) throws -> UUID {
        let descriptor = FetchDescriptor<LuggageModel>()
        return try container.mainContext.fetch(descriptor).first!.id
    }
    
    
    @Test("It should be able to create luggage")
    func addLuggage() async throws{
        
        let (repository, container) = try makeSUT()
       
        try await repository.add(luggage)
        
        let savedID = try fetchFirstLuggageID(in: container)
        let fetched = try await repository.getLuggage(id: savedID)

        #expect(fetched?.name == "Mala de Bordo")
        #expect(fetched?.liters == .s)
        #expect(fetched?.occupation == 2.0)
        
    }
    
    @Test("It should be able to update luggage name")
    func updateLuggage() async throws{
        let (repository, container) = try makeSUT()
        
        try await repository.add(luggage)
        
        let savedID = try fetchFirstLuggageID(in: container)
        
        
        let newLuggage = Luggage(id: savedID, name: "Maleta Grande", liters: .s, occupation: 2.0)
        
        try await repository.update(newLuggage)
        let fetched = try await repository.getLuggage(id: savedID)

        #expect(fetched?.name == newLuggage.name)
        #expect(fetched?.liters == newLuggage.liters)
        #expect(fetched?.occupation == newLuggage.occupation)
    }
    
    @Test("It should be able to delete luggage")
    func deleteLuggage() async throws{
        let (repository, container) = try makeSUT()
        
        try await repository.add(luggage)
        
        let savedID = try fetchFirstLuggageID(in: container)
        
        try await repository.delete(id: savedID)
        
        await #expect(throws: LuggageError.notFound){
            try await repository.getLuggage(id: savedID)
        }
    }
    
    @Test("It should be able to get luggage")
    func getLuggage() async throws{
        let (repository, container) = try makeSUT()
        
        try await repository.add(luggage)
        
        let savedID = try fetchFirstLuggageID(in: container)
        let fetched = try await repository.getLuggage(id: savedID)
        
        #expect(fetched?.name == luggage.name)
    }
    
    @Test("It should be throw Not Found for non-existent id's")
    func notFoundErrors() async throws {
        let (repository, _) = try makeSUT()
        
        let randomID = UUID()
        
        await #expect(throws: LuggageError.notFound) {
            try await repository.getLuggage(id: randomID)
        }
        await #expect(throws: LuggageError.notFound) {
            try await repository.delete(id: randomID)
        }
        await #expect(throws: LuggageError.notFound) {
            try await repository.update(Luggage(id: randomID, name: "Any", liters: .s, occupation: 1.0))
        }
    }
}
