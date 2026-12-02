//
//  UpdateLuggageInputBoundary.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 02/12/26.
//
import Foundation

protocol UpdateLuggageInputBoundary: Sendable {
    func updateLuggage(luggage: UpdateLuggageRequest) async throws -> LuggageResponse
    
    
}
