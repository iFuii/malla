//
//  UpdateLuggageItemsResponse.swift
//  Malla
//
//  Created by Julio Sampaio on 29/11/26.
//

import Foundation

/// A request payload containing the data needed to update a ``Luggage`` entity.
///
/// Defaults `occupation` to `0.0` if not provided.
struct UpdateLuggageRequest: Sendable  {
    var id: UUID
    var name: String
    var liters: LitersModel
    var occupation: Double = 0.0
    // [ALTERADO] tipo da bagagem (default mantém chamadas antigas compilando).
    var type: LuggageType = .rodinhas
}
