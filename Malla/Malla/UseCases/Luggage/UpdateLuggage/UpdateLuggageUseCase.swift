//
//  UpdateLuggageUseCase.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 02/12/26.
//
import Foundation

/// Handles the business logic for validating and updating a ``Luggage`` entity.
///
/// Conforms to ``UpdateLuggageInputBoundary``. Validates the luggage name with
/// ``LuggageNameValidator``, rejects blank names, disallowed characters, or non-positive
/// occupation values, and updates the entity through a ``LuggageRepository``.
class UpdateLuggageUseCase: UpdateLuggageInputBoundary {
    
    let luggageRepository: any LuggageRepository
    
    init(luggageRepository: any LuggageRepository) {
        self.luggageRepository = luggageRepository
    }
    
    func updateLuggage(luggage: UpdateLuggageRequest) async throws -> LuggageResponse {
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
        let luggageEntity = Luggage(id: luggage.id, name: trimmedName, liters: luggage.liters,
                                    occupation: luggage.occupation, type: luggage.type)
        
        try await luggageRepository.update(luggageEntity)
        return LuggageResponse(id: luggage.id, name: trimmedName, liters: luggage.liters, occupation: luggage.occupation)
    }
    
    
}
