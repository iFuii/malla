//
//  DeleteLuggageUseCase.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 02/12/26.
//
import Foundation

class DeleteLuggageUseCase: DeleteLuggageInputBoundary {
    
    private let luggageRepository: any LuggageRepository
    
    init(luggageRepository: any LuggageRepository) {
        self.luggageRepository = luggageRepository
    }
    
    func deleteLuggage(_ id: UUID) async throws {
        if id.uuidString.isEmpty {
            throw LuggageError.InvalidID
        }
        
        try await luggageRepository.delete(id: id)
    }
    
    
}
