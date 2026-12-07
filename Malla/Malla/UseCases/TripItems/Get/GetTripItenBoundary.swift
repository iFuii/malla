//
//  getTripItemBoundary.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 07/12/26.
//

import Foundation

protocol GetTripItenBoundary: Sendable {
    func get(luggage: UUID) async throws -> [TripItemModel]
}
