//
//  GetTripItenUseCase.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 07/12/26.
//

import Foundation

struct GetTripItenUseCase: GetTripItenBoundary{

    private let tripItemsRepository: any TripItemsRepository

      init(tripItemsRepository: any TripItemsRepository) {
          self.tripItemsRepository = tripItemsRepository
      }

      func get(luggage id: UUID) async throws -> [Items] {
          try await tripItemsRepository.getItems(luggage: id)
      }

}
