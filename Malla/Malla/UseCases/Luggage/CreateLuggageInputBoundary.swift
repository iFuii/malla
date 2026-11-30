//
//  CreateLuggageInputBoundary.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 30/11/26.
//
import Foundation

protocol CreateLuggageInputBoundary: Sendable {
    func createLuggage(luggage: CreateLuggageRequest) async throws -> CreateLuggageResponse
    
    
}
