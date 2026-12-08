//
//  UpdateLuggageInputBoundary.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 02/12/26.
//
import Foundation

/// Defines the input boundary (use case contract) for updating a ``Luggage`` entity.
protocol UpdateLuggageInputBoundary: Sendable {
    
    /// Validates and updates an existing ``Luggage`` entity from the given request.
    ///
    /// - Parameter luggage: The ``UpdateLuggageRequest`` containing the updated luggage data.
    /// - Returns: A ``LuggageResponse`` representing the updated luggage.
    /// - Throws: ``LuggageError/invalidOccupation`` if the occupation value is out of bounds,
    ///   ``LuggageError/emptyName`` if the name is blank,
    ///   or ``LuggageError/notFound`` if no matching luggage exists.
    func updateLuggage(luggage: UpdateLuggageRequest) async throws -> LuggageResponse
}
