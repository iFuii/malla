//
//  CreateLuggageUseCase.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 02/12/26.
//
import Foundation

/// Handles the business logic for validating and creating a new ``Luggage`` entity.
///
/// Conforms to ``CreateLuggageInputBoundary``. Trims whitespace from the luggage name,
/// rejects blank names or non-positive occupation values, and persists the entity
/// through a ``LuggageRepository``.
class CreateLuggageUseCase: CreateLuggageInputBoundary, Sendable {
    
    private let luggageRepository: any LuggageRepository
    
    init(luggageRepository: any LuggageRepository) {
        self.luggageRepository = luggageRepository
    }
    
    func createLuggage(luggage: CreateLuggageRequest) async throws -> LuggageResponse {
        if luggage.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw LuggageError.emptyName
        }
        if luggage.occupation <= 0 {
            throw LuggageError.InvalidOccupation
        }
        
        let trimmedName = luggage.name.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // [ALTERADO] repassa o tipo da bagagem para a entidade.
        let saveLuggage = Luggage(id: luggage.id, name: trimmedName, liters: luggage.liters,
                                  occupation: luggage.occupation, type: luggage.type)
        
        try await luggageRepository.add(saveLuggage)
    
        return LuggageResponse(id: luggage.id, name: trimmedName, liters: luggage.liters, occupation: luggage.occupation)
    }
    
        
}
