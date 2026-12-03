//
//  LuggageModel.swift
//  Malla
//
//  Created by Julio Sampaio on 29/11/26.
//

import Foundation
import SwiftUI

nonisolated struct Luggage: Identifiable, Sendable {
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
