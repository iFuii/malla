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
    
    
    func getLuggage(id: UUID) async throws -> LuggageResponse? {
        
        guard let luggage = try await luggageRepository.getLuggage(id: id) else {
            throw LuggageError.notFound
        }
        
        return LuggageResponse(id: luggage.id, name: luggage.name, liters: luggage.liters, occupation: luggage.occupation)
    }
    
    
}
