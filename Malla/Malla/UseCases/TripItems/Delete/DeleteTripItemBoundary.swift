//
//  DeleteTripItemBoundary.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 07/12/26.
//

import Foundation

protocol DeleteTripItemBoundary: Sendable{
    func deleteTripItem(itemIds: [UUID], luggege: UUID) async throws
}


