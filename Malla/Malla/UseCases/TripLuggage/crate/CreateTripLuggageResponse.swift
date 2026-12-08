//
//  CreateTripLuggageResponse.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 08/12/26.
//

struct CreateTripLuggageResponse: Sendable{
    var name: String
    var litersTotal: LitersModel
    var trip: TripModel
    var items: [TripItemModel]

}
