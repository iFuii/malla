//
//  UpdateTripLuggageResponse.swift
//  Malla
//

import Foundation

/// Response returned after successfully updating a trip luggage.
struct UpdateTripLuggageResponse: Sendable {
    /// Identifier of the updated trip luggage.
    var id: UUID
    /// Persisted trimmed name of the luggage.
    var name: String
    /// Persisted capacity in liters.
    var litersTotal: LitersModel
    /// Identifier of the trip associated with this luggage.
    var tripID: UUID
    /// Persisted domain items stored inside this luggage.
    var items: [Items]
}
