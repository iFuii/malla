//
//  GetTripItemUseCase.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 07/12/26.
//

import Foundation

/// Reads the checklist items of a trip.
///
/// The repository selects the source of a unified checklist. Existing callers can
/// still request items for a specific leg.
struct GetTripItemUseCase: GetTripItemInputBoundary {

    private let tripItemsRepository: any TripItemsRepository

    init(tripItemsRepository: any TripItemsRepository) {
        self.tripItemsRepository = tripItemsRepository
    }

    /// Returns the items of the given luggages from a single leg, scoped to `tripID` when provided.
    ///
    /// - Parameters:
    ///   - ids: The luggages of the trip. An empty list means the trip has no luggage yet, so the
    ///     result is empty instead of an error.
    ///   - tripID: Optional owning trip identifier to isolate items across trips sharing a luggage.
    ///   - isReturn: `false` for the outbound list, `true` for the return list.
    /// - Returns: The stored items, without ordering guarantees.
    func get(luggages ids: [UUID], tripID: UUID? = nil, isReturn: Bool) async throws -> [Items] {
        guard !ids.isEmpty else { return [] }
        return try await tripItemsRepository.getItems(luggages: ids, tripID: tripID, isReturn: isReturn)
    }

    /// Loads the unified checklist for a trip.
    func getChecklist(luggages ids: [UUID], tripID: UUID) async throws -> [Items] {
        guard !ids.isEmpty else { return [] }

        return try await tripItemsRepository.getChecklistItems(
            luggages: ids,
            tripID: tripID
        )
    }
}
