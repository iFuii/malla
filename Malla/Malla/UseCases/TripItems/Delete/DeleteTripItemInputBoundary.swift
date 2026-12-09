//
//  DeleteTripItemInputBoundary.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 07/12/26.
//

import Foundation

/// Input boundary for deleting one or more packing items from a luggage container.
protocol DeleteTripItemInputBoundary: Sendable {
    /// Deletes the specified items belonging to `luggage`, scoped to `tripID` when provided.
    ///
    /// - Parameters:
    ///   - itemIds: Identifiers of items to remove.
    ///   - luggage: Owning luggage identifier.
    ///   - tripID: Optional owning trip identifier to prevent cross-trip deletions.
    func deleteTripItem(itemIds: [UUID], luggage: UUID, tripID: UUID?) async throws
}

extension DeleteTripItemInputBoundary {
    /// Deletes items from `luggage` without an explicit trip scope.
    func deleteTripItem(itemIds: [UUID], luggage: UUID) async throws {
        try await deleteTripItem(itemIds: itemIds, luggage: luggage, tripID: nil)
    }
}


