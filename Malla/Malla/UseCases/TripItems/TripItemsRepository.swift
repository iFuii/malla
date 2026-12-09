//
//  TripItemsModel.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 02/12/26.
//

import Foundation

/// Persistence contract for luggage items.
///
/// [CHANGED] `getItems(luggage:)` became `getItems(luggages:isReturn:)`: the checklist shows the
/// outbound or the return list of every luggage in the trip at once, in a single query.
///
/// `updateChecked` and `closeOutbound` give the checklist what used to be handled by
/// `TripModel` (checking an item and closing the outbound list).
protocol TripItemsRepository: Sendable {

    func create(_ item: Items, luggage id: UUID) async throws

    func delete(item ids: [UUID], luggage id: UUID) async throws

    func updateQuantity(id: UUID, quantity: Int) async throws

    /// Checks or unchecks the item in the checklist.
    func updateChecked(id: UUID, isChecked: Bool) async throws

    func getItems(ids: [UUID]) async throws -> [Items]

    /// Items of the given luggage, from a single leg (outbound or return).
    func getItems(luggages ids: [UUID], isReturn: Bool) async throws -> [Items]

    /// Closes the outbound list: copies the items as return items, all unchecked.
    ///
    /// Idempotent: does nothing when the return list already exists.
    func closeOutbound(luggages ids: [UUID]) async throws
}
