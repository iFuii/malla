//
//  UpdateLuggageUseCase.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 02/12/26.
//
import Foundation

class UpdateLuggageUseCase: UpdateLuggageInputBoundary {
    
    let luggageRepository: any LuggageRepository
    
    init(luggageRepository: any LuggageRepository) {
        self.luggageRepository = luggageRepository
    }
    
    func updateLuggage(luggage: UpdateLuggageRequest) async throws -> LuggageResponse {
        if luggage.id.uuidString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw LuggageError.InvalidID
        }
        if luggage.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw LuggageError.emptyName
        }
        if luggage.occupation <= 0 {
            throw LuggageError.InvalidOccupation
        }
        
        let trimmedName = luggage.name.trimmingCharacters(in: .whitespacesAndNewlines)
        
        let luggageEntity = Luggage(id: luggage.id, name: trimmedName, liters: luggage.liters, occupation: luggage.occupation)
        
        try await luggageRepository.update(luggageEntity)
        return LuggageResponse(id: luggage.id, name: trimmedName, liters: luggage.liters, occupation: luggage.occupation)
    }
    
    
}
