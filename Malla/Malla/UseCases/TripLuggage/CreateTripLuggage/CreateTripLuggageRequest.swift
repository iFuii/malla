//
//  CreateTripLuggageRequest.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 08/12/26.
//
import Foundation

/// Request payload carrying the fields required to create a ``TripLuggage``.
struct CreateTripLuggageRequest: Sendable {
    /// Identifier to assign to the new trip luggage.
    var id: UUID
    /// Display name of the luggage.
    var name: String
    /// Capacity category in liters.
    var litersTotal: LitersModel
    /// Identifier of the trip that owns this luggage.
    var tripID: UUID
    /// Domain items to associate with the new luggage.
    var items: [Items]

    init(
        id: UUID = UUID(),
        name: String,
        litersTotal: LitersModel,
        tripID: UUID,
        items: [Items]
    ) {
        self.id = id
        self.name = name
        self.litersTotal = litersTotal
        self.tripID = tripID
        self.items = items
    }
}
