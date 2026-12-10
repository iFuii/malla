//
//  CreateLuggageUseCase.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 02/12/26.
//
import Foundation

/// Handles the business logic for validating and creating a new ``Luggage`` entity.
///
/// Conforms to ``CreateLuggageInputBoundary``. Validates the luggage name with
/// ``LuggageNameValidator``, rejects blank names, disallowed characters, or non-positive
/// occupation values, and persists the entity through a ``LuggageRepository``.
class CreateLuggageUseCase: CreateLuggageInputBoundary, Sendable {
    
    private let luggageRepository: any LuggageRepository
    
    init(luggageRepository: any LuggageRepository) {
        self.luggageRepository = luggageRepository
    }
    
    func createLuggage(luggage: CreateLuggageRequest) async throws -> LuggageResponse {
        let trimmedName: String
        switch LuggageNameValidator.validate(luggage.name) {
        case .valid(let validName):
            trimmedName = validName
        case .empty:
            throw LuggageError.emptyName
        case .invalidCharacters:
            throw LuggageError.invalidCharacters
        }
        if luggage.occupation <= 0 {
            throw LuggageError.InvalidOccupation
        }
        
        // [ALTERADO] repassa o tipo da bagagem para a entidade.
        let saveLuggage = Luggage(id: luggage.id, name: trimmedName, liters: luggage.liters,
                                  occupation: luggage.occupation, type: luggage.type)
        
        try await luggageRepository.add(saveLuggage)
    
        return LuggageResponse(id: luggage.id, name: trimmedName, liters: luggage.liters, occupation: luggage.occupation)
    }
    
        
}
