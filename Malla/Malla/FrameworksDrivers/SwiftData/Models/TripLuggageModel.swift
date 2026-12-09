//
//  TripLuggageModel.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 27/11/26.
//

import SwiftData
import Foundation

/// SwiftData persistence model representing a luggage container assigned to a trip.
@Model
final class TripLuggageModel {
    /// Unique identifier matching ``TripLuggage/id``.
    var id: UUID
    /// Display name of the trip luggage.
    var name: String
    /// Total liter capacity bucket of the trip luggage.
    var litersTotal: LitersModel

    /// Owning trip model, when attached to a trip.
    var trip: TripModel?

    /// Packing items stored inside this trip luggage.
    @Relationship(deleteRule: .nullify, inverse: \TripItemModel.luggage)
    var items: [TripItemModel]?

    /// Creates a persisted trip luggage model.
    ///
    /// - Parameters:
    ///   - id: Unique trip luggage identifier.
    ///   - name: Display name.
    ///   - litersTotal: Total capacity bucket.
    ///   - trip: Optional owning ``TripModel``.
    ///   - itens: Optional initial list of ``TripItemModel`` entries.
    init(id: UUID, name: String, litersTotal: LitersModel, trip: TripModel?, itens: [TripItemModel]?) {
        self.id = id
        self.name = name
        self.litersTotal = litersTotal
        
        self.trip = trip ?? nil
        self.items = itens ?? []
    }
}
