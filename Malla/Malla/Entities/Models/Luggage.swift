//
//  LuggageModel.swift
//  Malla
//
//  Created by Julio Sampaio on 29/11/26.
//

import Foundation
import SwiftUI

struct Luggage: Identifiable, Sendable {
    var id: UUID
    var name: String
    var liters: LitersModel
    var occupation: Double
    var trip: TripModel?
    var itens: [ItemModel]
}
