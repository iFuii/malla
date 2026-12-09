//
//  UpdateTripItemQuantityInputBoundary.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 08/12/26.
//

import Foundation

/// Input boundary for changing the quantity of an item.
///
/// Kept separate from the use case so the presentation layer depends only on this contract,
/// following the same pattern as ``CreateItemInputBoundary`` and ``DeleteTripItemInputBoundary``.
protocol UpdateTripItemQuantityInputBoundary: Sendable {

    /// Sets the item quantity.
    ///
    /// - Parameters:
    ///   - id: The identifier of the item.
    ///   - quantity: The new quantity. Must be greater than zero.
    /// - Throws: ``ItemsUseCaseError/invalidQuantity`` when the value is not positive, and
    ///   ``ItemsUseCaseError/notFound`` when the item does not exist.
    func execute(id: UUID, quantity: Int) async throws
}
