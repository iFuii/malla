//
//  LugaggeRepository.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 27/11/26.
//

import Foundation

/// Defines the data access contract for managing ``Luggage`` entities.
protocol LuggageRepository: Sendable {
    
    /// Saves a new ``Luggage`` entity to the repository.
    ///
    /// - Parameter luggage: The ``Luggage`` entity to save.
    /// - Throws: An error if the luggage cannot be persisted.
    func add(_ luggage: Luggage) async throws
    
    /// Deletes a ``Luggage`` entity with the given identifier.
    ///
    /// - Parameter id: The unique `UUID` of the ``Luggage`` to delete.
    /// - Throws: ``LuggageError/notFound`` if no matching luggage exists.
    func delete(id: UUID) async throws
    
    /// Updates an existing ``Luggage`` entity in the repository.
    ///
    /// - Parameter luggage: The ``Luggage`` entity containing the updated values.
    /// - Throws: ``LuggageError/notFound`` if no matching luggage exists.
    func update(_ luggage: Luggage) async throws
    
    /// Fetches all stored ``Luggage`` entities.
    ///
    /// - Returns: An array of ``Luggage`` entities, or `nil` if no items are found.
    /// - Throws: An error if the fetch operation fails.
    func getAllLuggages() async throws -> [Luggage]?
    
    /// Fetches a single ``Luggage`` entity by its identifier.
    ///
    /// - Parameter id: The unique `UUID` of the ``Luggage`` to fetch.
    /// - Returns: The matching ``Luggage`` entity, or `nil` if not found.
    /// - Throws: ``LuggageError/notFound`` if no matching luggage exists.
    func getLuggage(id: UUID) async throws -> Luggage?
}
