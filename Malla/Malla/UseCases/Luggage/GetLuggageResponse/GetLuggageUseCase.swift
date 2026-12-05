//
//  GetLuggageUseCase.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 02/12/26.
//
import Foundation

class GetLuggageUseCase: GetLuggageInputBoundary, Sendable {
    
    private let luggageRepository: any LuggageRepository
    
    init(luggageRepository: any LuggageRepository) {
        self.luggageRepository = luggageRepository
    }
    
    
    func getAllLuggages() async throws -> [Luggage]? {
        return try await luggageRepository.getAllLuggages()
    }
    
    func getLuggage(id: UUID) async throws -> Luggage? {
        return try await luggageRepository.getAllLuggages()?.first(where: { $0.id == id })
    }
    
}
