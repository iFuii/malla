//
//  DeleteTripItemUseCase.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 07/12/26.
//

import Foundation

struct DeleteTripItemUseCase: DeleteTripItemBoundary{
    private let repository: any TripItemsRepository
    
    init(repository: any TripItemsRepository) {
        self.repository = repository
    }
    
    func deleteTripItem(itemIds: [UUID], luggege: UUID) async throws {
        try await repository.delete(item: itemIds, luggage: luggege)
    }
    
}




