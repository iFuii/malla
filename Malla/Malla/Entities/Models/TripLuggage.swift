//
//  TripLuggage.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 07/12/26.
//

import Foundation

/// Pure domain entity representing a luggage assigned to a specific trip.
nonisolated struct TripLuggage: Identifiable, Sendable, Equatable {
    /// Unique identifier of the trip luggage.
    var id: UUID
    /// Display name of the luggage.
    var name: String
    /// Selected luggage capacity in liters.
    var litersTotal: LitersModel
    /// Identifier of the trip that owns this luggage.
    var tripID: UUID
    /// Domain items currently associated with this luggage.
    var items: [Items]

    /// Creates a trip luggage entity.
    ///
    /// - Parameters:
    ///   - id: Unique identifier (defaults to a new UUID).
    ///   - name: Display name of the luggage.
    ///   - litersTotal: Capacity category in liters.
    ///   - tripID: Identifier of the owning trip.
    ///   - items: Items stored inside this luggage.
    init(
        id: UUID = UUID(),
        name: String,
        litersTotal: LitersModel,
        tripID: UUID,
        items: [Items] = []
    ) {
        self.id = id
        self.name = name
        self.litersTotal = litersTotal
        self.tripID = tripID
        self.items = items
    }
}
