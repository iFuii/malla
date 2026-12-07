//
//  CreateTripInputBoundary.swift
//  Malla
//
//  Created by Julio Sampaio on 03/12/26.
//

import Foundation

protocol CreateTripInputBoundary: Sendable {
    func createTrip(_ trip: Trip) async throws
}
