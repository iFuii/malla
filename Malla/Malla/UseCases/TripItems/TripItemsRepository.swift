//
//  TripItemsRepository.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 02/12/26.
//

import Foundation

/// Persistence contract for luggage items.
///
/// Reads and deletions use the trip identifier to isolate checklists that share a bag.
/// Use ``getChecklistItems(luggages:tripID:)`` to load a trip's active items.
protocol TripItemsRepository: Sendable {

    /// Persists a new item linked to the given luggage (and scoped to `item.tripID` when present).
    func create(_ item: Items, luggage id: UUID) async throws

    /// Deletes the specified items belonging to `luggage`, scoped to `tripID` when provided.
    func delete(item ids: [UUID], luggage id: UUID, tripID: UUID?) async throws

    /// Updates the quantity of a single item by identifier.
    func updateQuantity(id: UUID, quantity: Int) async throws

    /// Checks or unchecks the item in the checklist.
    func updateChecked(id: UUID, isChecked: Bool) async throws

    /// Applies a confirmed draft in one transaction, preserving unrelated rows.
    func saveChecklistEdits(_ edits: ChecklistEdits) async throws

    /// Clears every checkmark and manual completion for the active checklist in one save.
    func resetChecklist(tripID: UUID) async throws

    /// Fetches items matching the specified identifiers.
    func getItems(ids: [UUID]) async throws -> [Items]

    /// Items of the given luggages, scoped to `tripID` when provided, from a single leg (outbound or return).
    func getItems(luggages ids: [UUID], tripID: UUID?, isReturn: Bool) async throws -> [Items]

    /// Returns the unified checklist items for the specified trip,
    /// preserving compatibility with legacy checklists.
    func getChecklistItems(luggages ids: [UUID], tripID: UUID) async throws -> [Items]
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
}
