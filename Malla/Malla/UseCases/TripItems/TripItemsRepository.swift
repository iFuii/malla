//
//  TripItemsModel.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 02/12/26.
//

import Foundation

/// Persistence contract for luggage items.
///
/// Operations that read, delete, or close outbound items accept an optional `tripID` so multiple
/// trips sharing the same registered luggage keep completely isolated checklists.
protocol TripItemsRepository: Sendable {

    /// Persists a new item linked to the given luggage (and scoped to `item.tripID` when present).
    func create(_ item: Items, luggage id: UUID) async throws

    /// Deletes the specified items belonging to `luggage`, scoped to `tripID` when provided.
    func delete(item ids: [UUID], luggage id: UUID, tripID: UUID?) async throws

    /// Updates the quantity of a single item by identifier.
    func updateQuantity(id: UUID, quantity: Int) async throws

    /// Checks or unchecks the item in the checklist.
    func updateChecked(id: UUID, isChecked: Bool) async throws

    /// Fetches items matching the specified identifiers.
    func getItems(ids: [UUID]) async throws -> [Items]

    /// Items of the given luggages, scoped to `tripID` when provided, from a single leg (outbound or return).
    func getItems(luggages ids: [UUID], tripID: UUID?, isReturn: Bool) async throws -> [Items]

    /// Returns the unified checklist items for the specified trip,
    /// preserving compatibility with legacy checklists.
    func getChecklistItems(luggages ids: [UUID], tripID: UUID) async throws -> [Items]

    /// Closes the outbound list for `tripID` (when provided) across `luggages`: copies the items
    /// as return items, all unchecked.
    ///
    /// Idempotent: does nothing when the return list already exists for that scope.
    func closeOutbound(luggages ids: [UUID], tripID: UUID?) async throws
}

extension TripItemsRepository {

    /// Deletes items belonging to `luggage` without an explicit trip scope.
    func delete(item ids: [UUID], luggage id: UUID) async throws {
        try await delete(item: ids, luggage: id, tripID: nil)
    }

    /// Reads items of the given luggages without an explicit trip scope.
    func getItems(luggages ids: [UUID], isReturn: Bool) async throws -> [Items] {
        try await getItems(luggages: ids, tripID: nil, isReturn: isReturn)
    }

    /// Closes the outbound list for the given luggages without an explicit trip scope.
    func closeOutbound(luggages ids: [UUID]) async throws {
        try await closeOutbound(luggages: ids, tripID: nil)
    }
}
