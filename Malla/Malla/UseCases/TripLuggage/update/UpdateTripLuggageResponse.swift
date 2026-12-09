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
    /// Trip associated with this luggage.
    var trip: TripModel
    /// Persisted items stored inside this luggage.
    var items: [TripItemModel]
}
