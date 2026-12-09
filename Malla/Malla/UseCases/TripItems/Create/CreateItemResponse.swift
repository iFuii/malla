//
//  GetItensResponse.swift
//  Malla
//
//  Created by Julio Sampaio on 27/11/26.
//

import Foundation

/// Output DTO returned after creating a packing item.
struct CreateItemResponse: Sendable {
    /// Unique identifier of the created item.
    var id: UUID
    /// Sanitized item display name.
    var name: String
    /// Quantity assigned to the item.
    var quantity: Int
    /// Unit volume in liters, if specified.
    var size: Double?
    /// Whether the item is marked as essential.
    var isEssencial: Bool
    
}
