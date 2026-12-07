//
//  SaveLuggageViewModelTests.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 06/12/26.
//
import Testing
import Foundation
@testable import Malla

struct SaveLuggageViewModelTests {
    private let repository = MockLuggageRepository()

    private func makeViewModel(existingItem: Luggage? = nil) -> SaveLuggageViewModel {
        let create = CreateLuggageUseCase(luggageRepository: repository)
        let update = UpdateLuggageUseCase(luggageRepository: repository)
        return SaveLuggageViewModel(update: update, create: create, existingItem: existingItem)
    }
        
    @Test("It should create a new luggage")
    func createSucess() async throws{
        let viewModel = makeViewModel()
        
        let luggageID = try await viewModel.saveLuggage("Small Luggage", .s, "2dasbdashdbashjdba44")
        
        let result = try #require(await repository.getLuggage(id: luggageID))
        
        #expect(result.name == "Small Luggage")
        #expect(result.liters == .s)
        #expect(result.occupation == 244.0)
    }
    
    @Test("It should be update a luggage")
    func updateSucess() async throws{
        
        let original = Luggage(id: UUID(), name: "Small Luggage", liters: .s, occupation: 2.0)
        try await repository.add(original)
        let viewModel = makeViewModel(existingItem: original)
        
        let updatedID = try await viewModel.updateLuggage(original.id, "Bigger Luggage", .xl, "3dasbdashdbashjdba.2dasdasdasdas2")
        
        let updated = try #require(await repository.getLuggage(id: original.id))
        #expect(updated.id == updatedID)
        #expect(updated.name == "Bigger Luggage")
        #expect(updated.liters == .xl)
        #expect(updated.occupation == 3.22)
    }
    
    
//    @Test("It should throw an error when luggage name is empty")
    
    
}
