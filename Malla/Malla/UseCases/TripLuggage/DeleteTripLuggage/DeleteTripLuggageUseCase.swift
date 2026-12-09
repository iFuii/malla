//
//  DeleteTripLuggageUseCase.swift
//  Malla
//

import Foundation

/// Deletes one or more trip luggages through ``TripLuggageRepository``.
struct DeleteTripLuggageUseCase: DeleteTripLuggageInputBoundary {

    private let repository: any TripLuggageRepository

    /// Creates the use case.
    ///
    /// - Parameter repository: Repository responsible for persisting trip luggages.
    init(repository: any TripLuggageRepository) {
        self.repository = repository
    }

    /// Validates that at least one identifier was provided and deletes the matching trip luggages.
    ///
    /// - Parameter request: Payload containing the identifiers to remove.
    /// - Throws: ``TripLuggageUseCaseError/emptyIds`` when `request.ids` is empty.
    func delete(_ request: DeleteTripLuggageRequest) async throws {
        guard !request.ids.isEmpty else {
            throw TripLuggageUseCaseError.emptyIds
        }
        try await repository.delete(luggageId: request.ids)
    }
}
