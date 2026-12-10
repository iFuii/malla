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

/// Unit tests covering luggage creation, update, deletion, and retrieval use cases.
@Suite("Luggage Use Cases")
struct UseCaseLuggageTests {
    
    let mockRepository = MockLuggageRepository()
    
    
    @Test("It should create a luggage and trim whitespace from name")
    func createSuccess() async throws {
        let sut = await CreateLuggageUseCase(luggageRepository: mockRepository)
        let request = CreateLuggageRequest(name: "  Mala Grande  ", liters: .s, occupation: 2.0)
        
        let response = try await sut.createLuggage(luggage: request)
        
        #expect(response.name == "Mala Grande")
        let saved = try await mockRepository.getLuggage(id: response.id)
        #expect(saved?.name == "Mala Grande")
    }
    
    
    @Test("It should throw errors when creating luggage with invalid fields")
        func createValidationErrors() async throws {
            let sut = await CreateLuggageUseCase(luggageRepository: mockRepository)
            
            let invalidOccupation = CreateLuggageRequest(name: "Mala", liters: .s, occupation: 0.0)
            let emptyName = CreateLuggageRequest(name: "   ", liters: .s, occupation: 2.0)
            
            await #expect(throws: LuggageError.InvalidOccupation) {
                try await sut.createLuggage(luggage: invalidOccupation)
            }
            await #expect(throws: LuggageError.emptyName) {
                try await sut.createLuggage(luggage: emptyName)
            }
        }

    @Test("It should create luggage with Portuguese accents, cedilla, numbers, and spaces")
    func createAcceptsAccentsCedillaNumbersAndSpaces() async throws {
        let sut = await CreateLuggageUseCase(luggageRepository: mockRepository)
        let validNames = ["Mala de Viagem 1", "Mochila Média", "Ação Coração 2"]

        for name in validNames {
            let request = CreateLuggageRequest(name: name, liters: .m, occupation: 2.0)
            let response = try await sut.createLuggage(luggage: request)
            #expect(response.name == name)
        }
    }

    @Test(
        "It should throw invalidCharacters when creating luggage with emojis or special characters",
        arguments: ["Mala 🧳", "✈️ Viagem", "Mala 👨‍👩‍👧‍👦", "Mala 1️⃣", "Mala@1", "Mala#2", "Mala!", "Mala-1", "Mala_1"]
    )
    func createRejectsDisallowedCharacters(invalidName: String) async throws {
        let sut = await CreateLuggageUseCase(luggageRepository: mockRepository)
        let request = CreateLuggageRequest(name: invalidName, liters: .m, occupation: 2.0)

        await #expect(throws: LuggageError.invalidCharacters) {
            try await sut.createLuggage(luggage: request)
        }
        let added = await mockRepository.addedLuggages
        #expect(added.isEmpty)
    }
    
    
    
    @Test("It should update an existing luggage")
        func updateSuccess() async throws {
            let existing = Luggage(id: UUID(), name: "Antiga", liters: .s, occupation: 2.0)
            try await mockRepository.add(existing)
            
            let sut = await UpdateLuggageUseCase(luggageRepository: mockRepository)
            let request = UpdateLuggageRequest(id: existing.id, name: "  Nova  ", liters: .m, occupation: 5.0)
            
            _ = try await sut.updateLuggage(luggage: request)
            
            let updated = try await mockRepository.getLuggage(id: existing.id)
            #expect(updated?.name == "Nova")
            #expect(updated?.liters == .m)
            #expect(updated?.occupation == 5.0)
        }
    
    
    @Test("It should throw errors when updating luggage with invalid fields")
        func updateValidationErrors() async throws {
            let sut = await UpdateLuggageUseCase(luggageRepository: mockRepository)
            
            let invalidOccupation = UpdateLuggageRequest(id: UUID(), name: "Mala", liters: .s, occupation: 0.0)
            let emptyName = UpdateLuggageRequest(id: UUID(), name: "   ", liters: .s, occupation: 2.0)
            
            await #expect(throws: LuggageError.InvalidOccupation) {
                try await sut.updateLuggage(luggage: invalidOccupation)
            }
            await #expect(throws: LuggageError.emptyName) {
                try await sut.updateLuggage(luggage: emptyName)
            }
        }

    @Test("It should update luggage with Portuguese accents, cedilla, numbers, and spaces")
    func updateAcceptsAccentsCedillaNumbersAndSpaces() async throws {
        let existing = Luggage(id: UUID(), name: "Antiga", liters: .s, occupation: 2.0)
        try await mockRepository.add(existing)

        let sut = await UpdateLuggageUseCase(luggageRepository: mockRepository)
        let request = UpdateLuggageRequest(id: existing.id, name: "Mochila Média 2", liters: .l, occupation: 3.0)

        let response = try await sut.updateLuggage(luggage: request)
        #expect(response.name == "Mochila Média 2")
        let updated = try await mockRepository.getLuggage(id: existing.id)
        #expect(updated?.name == "Mochila Média 2")
    }

    @Test(
        "It should throw invalidCharacters when updating luggage with emojis or special characters",
        arguments: ["Mala 🧳", "✈️ Viagem", "Mala 👨‍👩‍👧‍👦", "Mala@1", "Mala#2", "Mala!", "Mala/1"]
    )
    func updateRejectsDisallowedCharacters(invalidName: String) async throws {
        let existing = Luggage(id: UUID(), name: "Mala Original", liters: .s, occupation: 2.0)
        try await mockRepository.add(existing)

        let sut = await UpdateLuggageUseCase(luggageRepository: mockRepository)
        let request = UpdateLuggageRequest(id: existing.id, name: invalidName, liters: .m, occupation: 3.0)

        await #expect(throws: LuggageError.invalidCharacters) {
            try await sut.updateLuggage(luggage: request)
        }
        let persisted = try await mockRepository.getLuggage(id: existing.id)
        #expect(persisted?.name == "Mala Original")
    }
    
    
    
    
    @Test("It should delete an existing luggage")
        func deleteSuccess() async throws {
            let existing = Luggage(id: UUID(), name: "Mala", liters: .s, occupation: 2.0)
            try await mockRepository.add(existing)
            
            let sut = await DeleteLuggageUseCase(luggageRepository: mockRepository)
            
            try await sut.deleteLuggage(existing.id)
            
            await #expect(throws: LuggageError.notFound) {
                try await mockRepository.getLuggage(id: existing.id)
            }
        }
    
    @Test("It should get an existing luggage and throw notFound for unknown id")
        func getLuggage() async throws {
            let existing = Luggage(id: UUID(), name: "Mala", liters: .s, occupation: 2.0)
            try await mockRepository.add(existing)
            
            let sut = await GetLuggageUseCase(luggageRepository: mockRepository)
            
            let fetched = try await sut.getLuggage(id: existing.id)
            #expect(fetched?.name == existing.name)
            
            await #expect(throws: LuggageError.notFound) {
                try await sut.getLuggage(id: UUID())
            }
        }
}

