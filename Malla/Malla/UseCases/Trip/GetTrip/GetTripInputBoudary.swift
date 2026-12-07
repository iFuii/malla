//
//  GetTripInputBoudary.swift
//  Malla
//
//  Created by Julio Sampaio on 04/12/26.
//

import Foundation

protocol GetTripInputBoudary: Sendable {
    func getTrip() async throws -> [Trip]
}
