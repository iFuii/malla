//
//  LuggageItems.swift
//  Malla
//
//  Created by Julio Sampaio on 29/11/26.
//

import Foundation
import SwiftUI

struct LuggageItems: Identifiable, Sendable {
    var id: UUID
    var name: String
    var quantity: Int
    var size: Double?
    var isInLugagge: Bool
    var isEssencial: Bool
    
}
