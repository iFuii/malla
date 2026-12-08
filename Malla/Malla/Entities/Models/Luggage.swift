//
//  LuggageModel.swift
//  Malla
//
//  Created by Julio Sampaio on 29/11/26.
//

import Foundation

/// A domain entity representing a luggage item.
///
/// `Luggage` is a lightweight, thread-safe value type used across the domain and presentation layers
/// instead of the SwiftData persistence model ``LuggageModel``.
nonisolated struct Luggage: Identifiable, Sendable {
    var id: UUID
    var name: String
    var liters: LitersModel
    var occupation: Double
    var type: LuggageType
    
    init(id: UUID, name: String, liters: LitersModel, occupation: Double, type: LuggageType = .rodinhas) {
        self.id = id
        self.name = name
        self.liters = liters
        self.occupation = occupation
        self.type = type
    }
}
