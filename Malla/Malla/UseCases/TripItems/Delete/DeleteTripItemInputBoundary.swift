//
//  DeleteTripItemInputBoundary.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 07/12/26.
//

import Foundation

protocol DeleteTripItemInputBoundary: Sendable{
    func deleteTripItem(itemIds: [UUID], luggage: UUID) async throws
}


