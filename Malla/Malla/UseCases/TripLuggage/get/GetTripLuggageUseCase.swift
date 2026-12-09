//
//  GetTripLuggageUseCase.swift
//  Malla
//

import Foundation

/// Fetches a single ``TripLuggage`` from ``TripLuggageRepository``.
struct GetTripLuggageUseCase: GetTripLuggageInputBoundary {

    private let repository: any TripLuggageRepository

    /// Creates the use case.
    ///
    /// - Parameter repository: Repository responsible for reading trip luggages.
    init(repository: any TripLuggageRepository) {
        self.repository = repository
    }

    /// Returns the trip luggage matching `id`, or `nil` when none exists.
    ///
    /// - Parameter id: Unique identifier of the trip luggage.
    /// - Returns: The matching ``TripLuggage``, or `nil` if not found.
    func get(id: UUID) async throws -> TripLuggage? {
        try await repository.get(luggageIDs: id)
    }
}
