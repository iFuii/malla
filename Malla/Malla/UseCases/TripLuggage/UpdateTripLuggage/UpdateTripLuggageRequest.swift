//
//  UpdateTripLuggageRequest.swift
//  Malla
//

import Foundation

/// Request payload carrying updated values for an existing trip luggage.
struct UpdateTripLuggageRequest: Sendable {
    /// Identifier of the trip luggage to update.
    var id: UUID
    /// Updated display name of the luggage.
    var name: String
    /// Updated capacity in liters.
    var litersTotal: LitersModel
    /// Identifier of the trip associated with this luggage.
    var tripID: UUID
    /// Updated list of domain items stored inside this luggage.
    var items: [Items]
}
