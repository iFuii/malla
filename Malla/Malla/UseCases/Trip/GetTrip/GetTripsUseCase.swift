//
//  GetTripUseCase.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 30/11/26.
//

import Foundation

/// Retrieves all trips from ``TripRepository``.
struct GetTripsUseCase: GetTripInputBoundary, GetTripListInputBoundary {
    private let repository: any TripRepository
    
    /// Creates the get-trips use case.
    ///
    /// - Parameter repository: Trip persistence boundary.
    init(repository: any TripRepository) {
        self.repository = repository
    }
    
    func getTripList() async throws -> TripListSnapshot {
        try await repository.getTripList()
    }

    /// Fetches all persisted trips.
    ///
    /// - Returns: Array of ``Trip`` entities.
    func getTrip() async throws -> [Trip] {
        try await repository.get()
    }
}
