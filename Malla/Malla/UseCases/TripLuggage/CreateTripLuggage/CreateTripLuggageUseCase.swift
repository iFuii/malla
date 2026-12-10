//
//  CreateTripLuggageUseCase.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 08/12/26.
//

import Foundation

/// Validates and creates a new ``TripLuggage`` through ``TripLuggageRepository``.
struct CreateTripLuggageUseCase: CreateTripLuggageInputBoundary {

    private let repository: any TripLuggageRepository

    /// Creates the use case.
    ///
    /// - Parameter repository: Repository responsible for persisting trip luggages.
    init(repository: any TripLuggageRepository) {
        self.repository = repository
    }

    /// Validates the request fields and persists the new trip luggage.
    ///
    /// - Parameter request: Input fields describing the new trip luggage.
    /// - Returns: A ``CreateTripLuggageResponse`` reflecting the persisted state.
    /// - Throws: ``TripLuggageUseCaseError/emptyName`` when the trimmed name is empty,
    ///   ``LuggageError/invalidCharacters`` when the name contains emojis or special characters,
    ///   ``TripLuggageUseCaseError/emptyItems`` when no items are provided, or
    ///   ``TripLuggageUseCaseError/emptyTrip`` when the trip does not exist.
    func create(_ request: CreateTripLuggageRequest) async throws -> CreateTripLuggageResponse {
        let trimmedName: String
        switch LuggageNameValidator.validate(request.name) {
        case .valid(let validName):
            trimmedName = validName
        case .empty:
            throw TripLuggageUseCaseError.emptyName
        case .invalidCharacters:
            throw LuggageError.invalidCharacters
        }
        guard !request.items.isEmpty else {
            throw TripLuggageUseCaseError.emptyItems
        }
        guard try await repository.tripExists(id: request.tripID) else {
            throw TripLuggageUseCaseError.emptyTrip
        }

        let luggage = TripLuggage(
            id: request.id,
            name: trimmedName,
            litersTotal: request.litersTotal,
            tripID: request.tripID,
            items: request.items
        )

        try await repository.add(luggage)

        return CreateTripLuggageResponse(
            id: luggage.id,
            name: luggage.name,
            litersTotal: luggage.litersTotal,
            tripID: luggage.tripID,
            items: luggage.items
        )
    }
}
