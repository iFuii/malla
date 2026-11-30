//
//  ItemResponde.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 30/11/26.
//
import Foundation

struct ItemResponse: Sendable {
    var id: UUID
    var name: String
    var quantity: Int
    var size: Double?
    var isInLuggage: Bool
    var isEssencial: Bool
}
