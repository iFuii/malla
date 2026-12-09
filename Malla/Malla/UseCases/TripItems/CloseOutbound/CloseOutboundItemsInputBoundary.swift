//
//  CloseOutboundItemsInputBoundary.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 08/12/26.
//

import Foundation

/// Input boundary for copying the outbound checklist into the return checklist.
///
/// Scopes the copy to `tripID` when provided so closing the outbound checklist for one trip
/// never creates return items for another trip sharing the same registered luggage.
protocol CloseOutboundItemsInputBoundary: Sendable {

    /// Copies the outbound items of the given luggages (scoped to `tripID` when provided) into
    /// return items, all unchecked.
    ///
    /// - Parameters:
    ///   - luggages: The luggages of the trip. An empty list throws
    ///     ``ItemsUseCaseError/emptyLuggage``.
    ///   - tripID: Optional owning trip identifier to isolate the outbound close operation.
    /// - Throws: ``ItemsUseCaseError/emptyLuggage`` when the trip has no luggage.
    func execute(luggages: [UUID], tripID: UUID?) async throws
}

extension CloseOutboundItemsInputBoundary {
    /// Copies outbound items for `luggages` without an explicit trip scope.
    func execute(luggages: [UUID]) async throws {
        try await execute(luggages: luggages, tripID: nil)
    }
}
