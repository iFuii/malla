//
//  Items.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 30/11/26.
//

import Foundation

struct Items: Identifiable, Sendable, Equatable{
    var id: UUID
    var name: String
    var quantity: Int
    var size: Double?
    var isEssencial: Bool
    var trip: TripModel?
    var luggage: TripLuggageModel?
    
    init(id: UUID = UUID(), name: String, quantity: Int, size: Double? = nil, isEssencial: Bool, trip: TripModel? = nil, luggage: TripLuggageModel? = nil) {
        self.id = id
        self.name = name
        self.quantity = quantity
        self.size = size
        self.isEssencial = isEssencial
        self.trip = trip
        self.luggage = luggage
    }
    
}
