//
//  CreateTripLuggageInputBoundary.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 08/12/26.
//

import Foundation

/// Input boundary for creating a trip-scoped luggage container.
protocol CreateTripLuggageInputBoundary: Sendable {
    /// Validates and persists a new ``TripLuggage`` from `request`.
    ///
    /// - Parameter request: Creation parameters including name, liters, and trip identifier.
    /// - Returns: A ``CreateTripLuggageResponse`` describing the created trip luggage.
    func create(_ request: CreateTripLuggageRequest) async throws -> CreateTripLuggageResponse
}
