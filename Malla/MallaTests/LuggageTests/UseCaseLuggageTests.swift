//
//  UseCaseLuggageTests.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 02/12/26.
//
import Foundation
import Testing
@testable import Malla
import SwiftData

struct UseCaseLuggageTests {
    
    let mockRepository = MockLuggageRepository()
    
    
    @Test("It should be possible to create a new luggage")
    func create() async throws {
        let createUseCase = await CreateLuggageUseCase(luggageRepository: mockRepository)
        
        let luggage = CreateLuggageRequest(name: "nothing", liters: .s, occupation: 0.0)
        let luggage2 = CreateLuggageRequest(name: " ", liters: .s, occupation: 2.0)
        
        await #expect(throws: LuggageError.InvalidOccupation){
            try await createUseCase.createLuggage(luggage: luggage)
        }
        await #expect(throws: LuggageError.emptyName){
            try await createUseCase.createLuggage(luggage: luggage2)
        }
        
    }
    
    @Test("It should be possible to update a luggage")
    func update() async throws {
        let updateUseCase = await UpdateLuggageUseCase(luggageRepository: mockRepository)
        
        let luggage = UpdateLuggageRequest(id: UUID(), name: "nothing", liters: .s, occupation: 0.0)
        let luggage2 = UpdateLuggageRequest(id: UUID(), name: " ", liters: .s, occupation: 2.0)
        
        
        
        await #expect(throws: LuggageError.InvalidOccupation){
            try await updateUseCase.updateLuggage(luggage: luggage)
        }
        await #expect(throws: LuggageError.emptyName){
            try await updateUseCase.updateLuggage(luggage: luggage2)
        }
        
    }
    
    @Test("It should be possible to delete a luggage")
    func delete() async throws {
        let createUseCase = await CreateLuggageUseCase(luggageRepository: mockRepository)
        let deleteUseCase = await DeleteLuggageUseCase(luggageRepository: mockRepository)
        let get = await GetLuggageUseCase(luggageRepository: mockRepository)
        
        let luggage = CreateLuggageRequest(name: "nothing", liters: .s, occupation: 2.0)
        
        let create = try await createUseCase.createLuggage(luggage: luggage)
        
        try await deleteUseCase.deleteLuggage(create.id)

        
        await #expect(throws: LuggageError.notFound){
            try await get.getLuggage(id: create.id)
        }
        
    }
    @Test("It should be possible to get a luggage")
    func get() async throws {
        let get = await GetLuggageUseCase(luggageRepository: mockRepository)
        
        let createUseCase = await CreateLuggageUseCase(luggageRepository: mockRepository)
        let luggage = CreateLuggageRequest(name: "nothing", liters: .s, occupation: 2.0)
        let create = try await createUseCase.createLuggage(luggage: luggage)
        
        #expect(try await get.getLuggage(id: create.id)?.name == create.name)
        await #expect(throws: LuggageError.notFound){
            try await get.getLuggage(id: UUID())
        }
    }
}
