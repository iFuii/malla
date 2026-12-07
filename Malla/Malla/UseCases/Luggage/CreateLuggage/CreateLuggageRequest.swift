//
//  CreateLugaggeRequest.swift
//  Malla
//
//  Created by Julio Sampaio on 29/11/26.
//

import Foundation

struct CreateLuggageRequest: Sendable {
    var id: UUID = UUID()
    var name: String
    var liters: LitersModel
    var occupation: Double = 0.0
    // [ALTERADO] tipo da bagagem (default mantém chamadas antigas compilando).
    var type: LuggageType = .rodinhas
}
