//
//  GetLuggageInputBoundary.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 02/12/26.
//
import Foundation

/// Defines the input boundary (use case contract) for fetching ``Luggage`` entities.
protocol GetLuggageInputBoundary: Sendable {
    
    /// Fetches all stored ``Luggage`` entities.
    ///
    /// - Returns: An array of ``Luggage`` entities (empty if none exist), or `nil` if unavailable.
    /// - Throws: An error if the fetch operation fails.
    func getAllLuggages() async throws -> [Luggage]?
    
    /// Fetches a ``Luggage`` entity with the given identifier.
    ///
    /// - Parameter id: The unique `UUID` of the ``Luggage`` to fetch.
    /// - Returns: The matching ``Luggage`` entity, or `nil` if not found.
    /// - Throws: ``LuggageError/notFound`` if no matching luggage exists.
    func getLuggage(id: UUID) async throws -> Luggage?
}
