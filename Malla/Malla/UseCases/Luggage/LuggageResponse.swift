//
//  CreateLugaggeResponse.swift
//  Malla
//
//  Created by Julio Sampaio on 29/11/26.
//

import Foundation

struct CreateLuggageResponse: Sendable {
    var id: UUID
    var name: String
    var liters: LitersModel
    var occupation: Double
    var tripID: UUID
    var itemsCount: Int
}
