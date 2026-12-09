//
//  ItemResponde.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 30/11/26.
//
import Foundation

/// Output DTO representing a packing item returned by item queries or updates.
struct ItemResponse: Sendable {
    /// Unique item identifier.
    var id: UUID
    /// Item display name.
    var name: String
    /// Item quantity.
    var quantity: Int
    /// Unit volume in liters, if specified.
    var size: Double?
    /// Whether the item is currently placed in a luggage container.
    var isInLuggage: Bool
    /// Whether the item is marked as essential.
    var isEssencial: Bool
}
