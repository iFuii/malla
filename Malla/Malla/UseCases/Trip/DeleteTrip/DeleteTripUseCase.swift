//
//  DeleteTripUseCase.swift
//  Malla
//
//  Created by Julio Sampaio on 03/12/26.
//

import Foundation

struct DeleteTripUseCase: DeleteTripInputBoudary {
    private let repository: any TripRepository
    
    init(repository: any TripRepository) {
        self.repository = repository
    }
    
    func deleteTrip(tripID: UUID) async throws {
        try await repository.delete(tripID: tripID)
    }
}
