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

/// Integration tests for ``SwiftDataLuggageRepository`` using an in-memory SwiftData container.
@MainActor
struct SwiftDataLuggageRepositoryTests {
    
    private let luggageMock = LuggageMock()
    
    //let luggage = LuggageMock.seedTrip()

    
    @Test("It should be able to create luggage")
    func addLuggage() async throws{
        
        let (repository, container) = try luggageMock.makeSUT()
        
        let savedLuggage = try luggageMock.seedLuggage(in: container)
        try await repository.add(savedLuggage)
        let savedID = try luggageMock.fetchFirstLuggageID(in: container)
        let fetched = try await repository.getLuggage(id: savedID)

        #expect(fetched?.name == "Small Luggage")
        #expect(fetched?.liters == .s)
        #expect(fetched?.occupation == 2.0)
        
    }
    
    @Test("It should keep the luggage type when creating")
    func addLuggageKeepsType() async throws {
        let (repository, _) = try luggageMock.makeSUT()
        let luggage = Luggage(id: UUID(), name: "Backpack", liters: .m, occupation: 2.0, type: .mochila)

        try await repository.add(luggage)
        let fetched = try await repository.getLuggage(id: luggage.id)

        #expect(fetched?.type == .mochila)
    }

    @Test("It should be able to update luggage name")
    func updateLuggage() async throws{
        let (repository, container) = try luggageMock.makeSUT()
        
        let savedLuggage = try luggageMock.seedLuggage(in: container)
        try await repository.add(savedLuggage)
        
        let savedID = try luggageMock.fetchFirstLuggageID(in: container)
        
        let newLuggage = Luggage(id: savedID, name: "Big Luggage", liters: .s, occupation: 2.0)
        
        try await repository.update(newLuggage)
        let fetched = try await repository.getLuggage(id: savedID)

        #expect(fetched?.name == newLuggage.name)
        #expect(fetched?.liters == newLuggage.liters)
        #expect(fetched?.occupation == newLuggage.occupation)
    }
    
    @Test("It should be able to delete luggage")
    func deleteLuggage() async throws{
        let (repository, container) = try luggageMock.makeSUT()
        
        let savedLuggage = try luggageMock.seedLuggage(in: container)
        try await repository.add(savedLuggage)
        
        let savedID = try luggageMock.fetchFirstLuggageID(in: container)
        
        try await repository.delete(id: savedID)
        
        await #expect(throws: LuggageError.notFound){
            try await repository.getLuggage(id: savedID)
        }
    }
    
    @Test("It should be able to get luggage")
    func getLuggage() async throws{
        let (repository, container) = try luggageMock.makeSUT()
        
        let savedLuggage = try luggageMock.seedLuggage(in: container)
        try await repository.add(savedLuggage)
        
        let savedID = try luggageMock.fetchFirstLuggageID(in: container)
        let fetched = try await repository.getLuggage(id: savedID)
        
        #expect(fetched?.name == savedLuggage.name)
    }
    
    @Test("It should be throw Not Found for non-existent id's")
    func notFoundErrors() async throws {
        let (repository, _) = try luggageMock.makeSUT()
        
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
