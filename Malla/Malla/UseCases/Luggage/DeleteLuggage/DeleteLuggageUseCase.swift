//
//  DeleteLuggageUseCase.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 02/12/26.
//
import Foundation

/// Handles the business logic for deleting a ``Luggage`` entity.
///
/// Conforms to ``DeleteLuggageInputBoundary`` and delegates the removal
/// to a ``LuggageRepository``.
class DeleteLuggageUseCase: DeleteLuggageInputBoundary {
    
    private let luggageRepository: any LuggageRepository
    
    init(luggageRepository: any LuggageRepository) {
        self.luggageRepository = luggageRepository
    }
    
    func deleteLuggage(_ id: UUID) async throws {
        try await luggageRepository.delete(id: id)
    }
    
    
}
