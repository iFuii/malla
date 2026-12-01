//
//  LugaggeModel.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 26/11/26.
//

import SwiftData
import Foundation

@Model
final class LuggageModel {
    
    var id: UUID
    var name: String
    var liters: LitersModel
    var occupation: Double
    var trip: TripModel?
    var itens: [ItemModel]
    
    init(id: UUID,name: String, liters: LitersModel, occupation: Double, trip: TripModel, itens: [ItemModel]) {
        self.id = id
        self.name = name
        self.liters = liters
        self.occupation = occupation
        self.trip = trip
        self.itens = itens
    }
}
