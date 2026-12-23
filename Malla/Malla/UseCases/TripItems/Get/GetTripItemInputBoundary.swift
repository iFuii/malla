//
//  getTripItemBoundary.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 07/12/26.
//

import Foundation

/// Read boundary of the checklist items.
///
/// Supports unified trip checklists and explicit leg queries for existing callers.
protocol GetTripItemInputBoundary: Sendable {
    /// Returns the items of `luggages` for the specified leg, scoped to `tripID` when present.
    ///
    /// - Parameters:
    ///   - luggages: Identifiers of the luggages to read.
    ///   - tripID: Optional owning trip identifier to isolate per-trip items.
    ///   - isReturn: `false` for outbound items, `true` for return items.
    /// - Returns: The matching domain items.
    func get(luggages: [UUID], tripID: UUID?, isReturn: Bool) async throws -> [Items]

    /// Returns the unified checklist for the specified trip.
    func getChecklist(luggages: [UUID], tripID: UUID) async throws -> [Items]
}

extension GetTripItemInputBoundary {
    /// Returns standalone luggage items without an explicit trip scope.
    func get(luggages: [UUID], isReturn: Bool) async throws -> [Items] {
        try await get(luggages: luggages, tripID: nil, isReturn: isReturn)
    }
}
