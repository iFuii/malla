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
    /// Trip associated with this luggage.
    var trip: TripModel
    /// Updated list of items stored inside this luggage.
    var items: [TripItemModel]
}
