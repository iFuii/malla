//
//  TripLuggageModel.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 27/11/26.
//

import SwiftData
import Foundation

@Model
final class TripLuggageModel {
    var id: UUID
    var name: String
    var litersTotal: LitersModel

    var trip: TripModel?

    @Relationship(deleteRule: .nullify, inverse: \TripItemModel.luggage)
    var items: [TripItemModel]?

    init(id: UUID, name: String, litersTotal: LitersModel, trip: TripModel?, itens: [TripItemModel]?) {
        self.id = id
        self.name = name
        self.litersTotal = litersTotal
        
        self.trip = trip ?? nil
        self.items = itens ?? []
    }
}
