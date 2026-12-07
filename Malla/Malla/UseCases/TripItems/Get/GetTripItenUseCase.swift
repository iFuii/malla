//
//  GetTripItenUseCase.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 07/12/26.
//

import Foundation

struct GetTripItenUseCase: GetTripItenBoundary{
   

    private let tripItemsRepository: any TripItemsRepository
    private let luggageRepository: any LuggageRepository
   
    init(tripItemsRepository: any TripItemsRepository, luggageRepository: any LuggageRepository) {
        self.tripItemsRepository = tripItemsRepository
        self.luggageRepository = luggageRepository
    }
    
    func get(luggage: UUID) async throws -> [TripItemModel] {
        guard let luggage = try await luggageRepository.getLuggage(id: luggage) else {
            throw LuggageError.notFound
        }
     return []
    }
    
 
}
