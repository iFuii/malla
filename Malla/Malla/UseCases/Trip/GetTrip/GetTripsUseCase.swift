//
//  GetTripUseCase.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 30/11/26.
//

import Foundation

struct GetTripsUseCase: GetTripInputBoundary, Sendable {
    private let repository: any TripRepository
    
    init(repository: any TripRepository) {
        self.repository = repository
    }
    
    func getTrip() async throws -> [Trip] {
        try await repository.get()
    }
}
