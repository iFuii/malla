//
//  CreateTripLuggageBoundary.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 08/12/26.
//

import Foundation

protocol CreateTripLuggageBoundary: Sendable {
    func create(_ request: CreateTripLugageRequeste) async throws -> CreateTripLuggageResponse
}
