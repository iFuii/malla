//
//  TripLuggage.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 07/12/26.
//

import Foundation

struct TripLuggage: Identifiable, Sendable, Equatable{
    var id: UUID
    var name: String
    var litersTotal: LitersModel
    var trip: TripModel
    var items: [TripItemModel]

    init(
        id: UUID = UUID(),
        name: String,
        litersTotal: LitersModel,
        trip: TripModel,
        items: [TripItemModel]
    ) {
        self.id = id
        self.name = name
        self.litersTotal = litersTotal
        self.trip = trip
        self.items = items
    }
}
