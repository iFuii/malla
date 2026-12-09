//
//  GetTripLuggageInputBoundary.swift
//  Malla
//

import Foundation

/// Input boundary for fetching a trip luggage by identifier.
protocol GetTripLuggageInputBoundary: Sendable {
    /// Returns the trip luggage matching `id`, or `nil` when none exists.
    ///
    /// - Parameter id: Unique identifier of the trip luggage.
    /// - Returns: The matching ``TripLuggage``, or `nil` if not found.
    func get(id: UUID) async throws -> TripLuggage?
}
