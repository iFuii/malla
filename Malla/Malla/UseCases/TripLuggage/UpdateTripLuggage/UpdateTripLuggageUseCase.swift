//
//  UpdateTripLuggageUseCase.swift
//  Malla
//

import Foundation

/// Validates and updates an existing ``TripLuggage`` through ``TripLuggageRepository``.
struct UpdateTripLuggageUseCase: UpdateTripLuggageInputBoundary {

    private let repository: any TripLuggageRepository

    /// Creates the use case.
    ///
    /// - Parameter repository: Repository responsible for persisting trip luggages.
    init(repository: any TripLuggageRepository) {
        self.repository = repository
    }

    /// Validates the request fields and persists the updated trip luggage.
    ///
    /// - Parameter request: Updated trip luggage fields.
    /// - Returns: An ``UpdateTripLuggageResponse`` reflecting the persisted state.
    /// - Throws: ``TripLuggageUseCaseError/emptyName`` when the trimmed name is empty,
    ///   ``LuggageError/invalidCharacters`` when the name contains emojis or special characters,
    ///   ``TripLuggageUseCaseError/emptyTrip`` when the trip does not exist, or
    ///   ``TripLuggageUseCaseError/notFound`` when no trip luggage exists for `request.id`.
    func update(_ request: UpdateTripLuggageRequest) async throws -> UpdateTripLuggageResponse {
        let trimmedName: String
        switch LuggageNameValidator.validate(request.name) {
        case .valid(let validName):
            trimmedName = validName
        case .empty:
            throw TripLuggageUseCaseError.emptyName
        case .invalidCharacters:
            throw LuggageError.invalidCharacters
        }
        guard try await repository.tripExists(id: request.tripID) else {
            throw TripLuggageUseCaseError.emptyTrip
        }
        guard try await repository.get(luggageIDs: request.id) != nil else {
            throw TripLuggageUseCaseError.notFound
        }

        let updatedLuggage = TripLuggage(
            id: request.id,
            name: trimmedName,
            litersTotal: request.litersTotal,
            tripID: request.tripID,
            items: request.items
        )

        try await repository.update(updatedLuggage)

        return UpdateTripLuggageResponse(
            id: updatedLuggage.id,
            name: updatedLuggage.name,
            litersTotal: updatedLuggage.litersTotal,
            tripID: updatedLuggage.tripID,
            items: updatedLuggage.items
        )
    }
}
