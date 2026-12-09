//
//  GetTripInputBoundary.swift
//  Malla
//
//  Created by Julio Sampaio on 04/12/26.
//

import Foundation

protocol GetTripInputBoundary: Sendable {
    func getTrip() async throws -> [Trip]
}
