//
//  UpdateLuggageItemsResponse.swift
//  Malla
//
//  Created by Julio Sampaio on 29/11/26.
//

import Foundation

struct UpdateLuggageRequest: Sendable  {
    var id: UUID
    var name: String
    var liters: LitersModel
    var occupation: Double = 0.0
}
