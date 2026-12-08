//
//  CreateLugaggeRequest.swift
//  Malla
//
//  Created by Julio Sampaio on 29/11/26.
//

import Foundation

/// A request payload containing the data needed to create a new ``Luggage`` entity.
///
/// Automatically generates a new `UUID` and defaults `occupation` to `0.0` if not provided.
struct CreateLuggageRequest: Sendable {
    var id: UUID = UUID()
    var name: String
    var liters: LitersModel
    var occupation: Double = 0.0
    // [ALTERADO] tipo da bagagem (default mantém chamadas antigas compilando).
    var type: LuggageType = .rodinhas
}
