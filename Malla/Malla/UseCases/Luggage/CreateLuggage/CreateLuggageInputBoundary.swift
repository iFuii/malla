//
//  CreateLuggageInputBoundary.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 30/11/26.
//
import Foundation


/// Defines the input boundary (use case contract) for creating a new ``Luggage`` entity.
protocol CreateLuggageInputBoundary: Sendable {
    /// Validates and creates a new ``Luggage`` entity from the given request.
    ///
    /// - Parameter luggage: The ``CreateLuggageRequest`` containing the new luggage data.
    /// - Returns: A ``LuggageResponse`` representing the created luggage.
    /// - Throws: ``LuggageError/invalidOccupation`` if the occupation value is out of bounds,
    ///   or ``LuggageError/emptyName`` if the name is blank.
    func createLuggage(luggage: CreateLuggageRequest) async throws -> LuggageResponse
}
