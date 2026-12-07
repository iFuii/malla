//
//  LuggageListViewModelTests.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 06/12/26.
//
import Testing
@testable import Malla
import Foundation

struct LuggageListViewModelTests {
    private let repository = MockLuggageRepository()
    private let deleteUseCase: DeleteLuggageUseCase
    private let getUseCase: GetLuggageUseCase
    private let viewModel: LuggageListViewModel
    
    init() {
        self.deleteUseCase = DeleteLuggageUseCase(luggageRepository: repository)
        self.getUseCase = GetLuggageUseCase(luggageRepository: repository)
        self.viewModel = LuggageListViewModel(delete: deleteUseCase, get: getUseCase)
    }
    
    private let luggageMock = LuggageMock()
    
    @Test("It should be possible to delete a luggage")
    func testDelete() async throws {
        let luggage = Luggage(id: UUID(), name: "Small Luggage", liters: .s, occupation: 2.0)
        try await repository.add(luggage)
        
        try await viewModel.delete(luggage.id)
        
        await #expect(throws: LuggageError.notFound) {
            try await repository.getLuggage(id: luggage.id)
        }
    }
    @Test("It should be possible to get all luggages")
    func getAllSucess() async throws {
        let luggage = Luggage(id: UUID(), name: "Small Luggage", liters: .s, occupation: 2.0)
        let luggage2 = Luggage(id: UUID(), name: "Big Luggage", liters: .xl, occupation: 4.0)
        try await repository.add(luggage)
        try await repository.add(luggage2)
        
        let result = try await viewModel.getAllLuggages()
        
        #expect(result?.count == 2)
        #expect(result?.first?.name == luggage.name)
        #expect(result?.first?.liters == luggage.liters)
        #expect(result?.first?.occupation == luggage.occupation)
        
        #expect(result?[1].name == luggage2.name)
        #expect(result?[1].liters == luggage2.liters)
        #expect(result?[1].occupation == luggage2.occupation)
    }
        
    
    
}
