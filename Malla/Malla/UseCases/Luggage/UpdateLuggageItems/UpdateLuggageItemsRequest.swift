//
//  UpdateLuggageItemsResponse.swift
//  Malla
//
//  Created by Julio Sampaio on 29/11/26.
//

import Foundation

struct UpdateLuggageItemsResponse: Sendable {
    var lugaggeID: UUID
    var updatedItems: [LuggageItems]
    var totalItemsCount: Int
    var updatedOccupation: Double
}
