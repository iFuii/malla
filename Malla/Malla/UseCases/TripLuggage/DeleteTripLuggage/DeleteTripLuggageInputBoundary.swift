//
//  DeleteTripLuggageInputBoundary.swift
//  Malla
//

import Foundation

/// Input boundary for deleting one or more trip luggages.
protocol DeleteTripLuggageInputBoundary: Sendable {
    /// Deletes the trip luggages identified in the request.
    ///
    /// - Parameter request: Payload containing the identifiers to remove.
    /// - Throws: ``TripLuggageUseCaseError/emptyIds`` when `request.ids` is empty, or a
    ///   repository error if persistence fails.
    func delete(_ request: DeleteTripLuggageRequest) async throws
}
