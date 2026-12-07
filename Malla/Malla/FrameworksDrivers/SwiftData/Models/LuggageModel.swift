//
//  LugaggeModel.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 26/11/26.
//

import SwiftData
import Foundation

/// A SwiftData persistence model representing a luggage item in the database.
///
/// `LuggageModel` is used exclusively within the data layer for local storage.
/// Avoid using it directly in the domain or presentation layers—map it to ``Luggage`` instead.
@Model
final class LuggageModel {
    
    var id: UUID
    var name: String
    var liters: LitersModel
    var occupation: Double
    
    init(id: UUID, name: String, liters: LitersModel, occupation: Double) {
        self.id = id
        self.name = name
        self.liters = liters
        self.occupation = occupation
    }
}
