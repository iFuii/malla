//
//  DeleteTripUseCase.swift
//  Malla
//
//  Created by Julio Sampaio on 03/12/26.
//

import Foundation

protocol DeleteTripUseCaseProtocol: Sendable {
    func execute(tripID: UUID) async throws
}

struct DeleteTripUseCase: DeleteTripUseCaseProtocol {
    private let repository: any TripRepository
    
    init(repository: any TripRepository) {
        self.repository = repository
    }
    
    func execute(tripID: UUID) async throws {
        try await repository.delete(tripID: tripID)
    }
}
