//
//  GetTripInputBoundary.swift
//  Malla
//
//  Created by Julio Sampaio on 04/12/26.
//

import Foundation

/// Input boundary for listing persisted trips.
protocol GetTripInputBoundary: Sendable {
    /// Returns all persisted ``Trip`` entities.
    func getTrip() async throws -> [Trip]
}
