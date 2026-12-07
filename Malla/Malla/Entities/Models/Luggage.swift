//
//  LuggageModel.swift
//  Malla
//
//  Created by Julio Sampaio on 29/11/26.
//

import Foundation
import SwiftUI

/// [ALTERADO] Base do Júlio. Único acréscimo: `type` (tipo da bagagem), com valor padrão
/// `.rodinhas` no `init` — por isso `Luggage(id:name:liters:occupation:)` usado nos testes do
/// Leonardo continua compilando.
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
