//
//  Items.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 30/11/26.
//

import Foundation

struct Items: Identifiable, Sendable {
    var id: UUID
    var name: String
    var quantity: Int
    var size: Double?
    var isInLugagge: Bool
    var isEssencial: Bool
}
