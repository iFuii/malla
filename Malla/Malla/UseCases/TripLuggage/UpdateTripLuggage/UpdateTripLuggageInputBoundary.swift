//
//  UpdateTripLuggageInputBoundary.swift
//  Malla
//

import Foundation

/// Input boundary for updating an existing trip luggage.
protocol UpdateTripLuggageInputBoundary: Sendable {
    /// Validates and persists changes to an existing trip luggage.
    ///
    /// - Parameter request: Updated trip luggage fields.
    /// - Returns: An ``UpdateTripLuggageResponse`` reflecting the persisted state.
    func update(_ request: UpdateTripLuggageRequest) async throws -> UpdateTripLuggageResponse
}
