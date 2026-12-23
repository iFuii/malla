//
//  GetTripInputBoundary.swift
//  Malla
//
//  Created by Julio Sampaio on 04/12/26.
//

import Foundation

/// A read-only summary for the trip cards. Automatic completion is never persisted.
nonisolated struct TripListSnapshot: Sendable {
    let trips: [Trip]
    let fullyCheckedTripIDs: Set<UUID>
}

/// Reads the extra checklist state only when the trip cards need it.
protocol GetTripListInputBoundary: Sendable {
    func getTripList() async throws -> TripListSnapshot
}

/// Input boundary for listing persisted trips.
protocol GetTripInputBoundary: Sendable {
    /// Returns all persisted ``Trip`` entities.
    func getTrip() async throws -> [Trip]
}
