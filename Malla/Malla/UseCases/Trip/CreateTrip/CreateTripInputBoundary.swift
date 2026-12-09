//
//  CreateTripInputBoundary.swift
//  Malla
//
//  Created by Julio Sampaio on 03/12/26.
//

import Foundation

/// Input boundary for creating and persisting a new trip.
protocol CreateTripInputBoundary: Sendable {
    /// Validates, persists, and schedules reminder notifications for `trip`.
    ///
    /// - Parameter trip: Trip domain entity to create.
    func createTrip(_ trip: Trip) async throws
}
