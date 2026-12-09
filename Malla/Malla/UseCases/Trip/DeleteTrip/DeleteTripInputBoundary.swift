//
//  DeleteTripInputBoundary.swift
//  Malla
//
//  Created by Julio Sampaio on 03/12/26.
//

import Foundation

protocol DeleteTripInputBoundary: Sendable {
    func deleteTrip(tripID: UUID) async throws
}
