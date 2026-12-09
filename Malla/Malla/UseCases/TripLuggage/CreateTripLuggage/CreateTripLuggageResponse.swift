//
//  CreateTripLuggageResponse.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 08/12/26.
//

import Foundation

/// Response returned after successfully creating a ``TripLuggage``.
struct CreateTripLuggageResponse: Sendable {
    /// Identifier of the persisted trip luggage.
    var id: UUID
    /// Persisted trimmed name of the luggage.
    var name: String
    /// Persisted capacity in liters.
    var litersTotal: LitersModel
    /// Identifier of the owning trip.
    var tripID: UUID
    /// Persisted domain items stored inside this luggage.
    var items: [Items]
}
