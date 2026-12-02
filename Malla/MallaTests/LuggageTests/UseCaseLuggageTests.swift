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
        
        let luggage = CreateLuggageRequest(name: " ", liters: .s, occupation: 0.0)
        
        await #expect(throws: LuggageError.InvalidOccupation){
            try await createUseCase.createLuggage(luggage: luggage)
        }
        await #expect(throws: LuggageError.emptyName){
            try await createUseCase.createLuggage(luggage: luggage)
        }
        
    }
    
}
