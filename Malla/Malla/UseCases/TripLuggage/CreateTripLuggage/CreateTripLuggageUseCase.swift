//
//  CreateTripLuggageUseCase.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 08/12/26.
//

import Foundation

struct CreateTripLuggageUseCase: CreateTripLuggageInputBoundary{
    
    let repository: TripLuggageRepository
    
    
    func create(_ request: CreateTripLuggageRequest) async throws -> CreateTripLuggageResponse {
        let trimmedName = request.name.trimmingCharacters(in: .whitespacesAndNewlines)
        
            guard !trimmedName.isEmpty else {
                throw TripLuggageUseCaseError.emptyName
            }
            guard !request.items.isEmpty else {
                throw TripLuggageUseCaseError.emptyItems
            }
            guard try await repository.tripExists(id: request.trip.id) else {
                   throw TripLuggageUseCaseError.emptyTrip
            }
        
        let luggage = TripLuggage(
            name: trimmedName,
            litersTotal: request.litersTotal,
            trip: request.trip,
            items: request.items
        )
        
        try await repository.add(luggage)
        
        return CreateTripLuggageResponse(
            name: luggage.name,
            litersTotal: luggage.litersTotal,
            trip: luggage.trip,
            items: luggage.items
        )

    }
    
    
    
}
