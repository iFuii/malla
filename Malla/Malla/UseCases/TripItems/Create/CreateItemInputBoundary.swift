//
//  CreateItemInputBoundary.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 30/11/26.
//

import Foundation

/// Input boundary for creating a new packing item inside a luggage container.
protocol CreateItemInputBoundary: Sendable {
    /// Validates and persists a new packing item from `request`.
    ///
    /// - Parameter request: Creation parameters for the item.
    /// - Returns: A ``CreateItemResponse`` describing the created item.
    func execute(_ request: CreateItemRequest) async throws -> CreateItemResponse
}
