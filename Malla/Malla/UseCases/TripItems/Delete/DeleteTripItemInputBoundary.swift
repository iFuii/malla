//
//  DeleteTripItemInputBoundary.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 07/12/26.
//

import Foundation

/// Input boundary for deleting one or more packing items from a luggage container.
protocol DeleteTripItemInputBoundary: Sendable{
    /// Deletes the specified items belonging to `luggage`.
    ///
    /// - Parameters:
    ///   - itemIds: Identifiers of items to remove.
    ///   - luggage: Owning luggage identifier.
    func deleteTripItem(itemIds: [UUID], luggage: UUID) async throws
}


