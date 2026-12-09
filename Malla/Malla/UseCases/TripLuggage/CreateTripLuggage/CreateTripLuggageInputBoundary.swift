//
//  CreateTripLuggageInputBoundary.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 08/12/26.
//

import Foundation

protocol CreateTripLuggageInputBoundary: Sendable {
    func create(_ request: CreateTripLuggageRequest) async throws -> CreateTripLuggageResponse
}
