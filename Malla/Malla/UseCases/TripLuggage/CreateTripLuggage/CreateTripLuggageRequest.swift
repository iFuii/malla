//
//  CreateTripLuggageRequest.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 08/12/26.
//
import Foundation

struct CreateTripLuggageRequest: Sendable{
    var id: UUID
    var name: String
    var litersTotal: LitersModel
    var trip: TripModel
    var items: [TripItemModel]

}
