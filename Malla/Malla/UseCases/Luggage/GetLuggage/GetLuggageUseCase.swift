//
//  GetLuggageUseCase.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 02/12/26.
//
import Foundation

/// Handles the business logic for fetching ``Luggage`` entities.
///
/// Conforms to ``GetLuggageInputBoundary`` and delegates fetch operations
/// to a ``LuggageRepository``.
class GetLuggageUseCase: GetLuggageInputBoundary, Sendable {
    
    private let luggageRepository: any LuggageRepository
    
    init(luggageRepository: any LuggageRepository) {
        self.luggageRepository = luggageRepository
    }
    
    
    func getAllLuggages() async throws -> [Luggage]? {
        return try await luggageRepository.getAllLuggages()
    }
    
    func getLuggage(id: UUID) async throws -> Luggage? {
        return try await luggageRepository.getLuggage(id: id)
    }
    
}
