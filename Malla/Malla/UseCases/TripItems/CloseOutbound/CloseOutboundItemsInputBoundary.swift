//
//  CloseOutboundItemsInputBoundary.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 08/12/26.
//

import Foundation

/// Input boundary for copying the outbound checklist into the return checklist.
///
/// Deliberately narrow: it only copies the items. Marking the trip as being on the return leg was
/// removed — the leg is derived from the return items — so this operation has a single write and
/// no trip save.
protocol CloseOutboundItemsInputBoundary: Sendable {

    /// Copies the outbound items of the given luggages into return items, all unchecked.
    ///
    /// - Parameter luggages: The luggages of the trip. An empty list throws
    ///   ``ItemsUseCaseError/emptyLuggage``.
    /// - Throws: ``ItemsUseCaseError/emptyLuggage`` when the trip has no luggage.
    func execute(luggages: [UUID]) async throws
}
