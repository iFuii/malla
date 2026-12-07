//
//  DeleteLuggageInputBoundary.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 02/12/26.
//
import Foundation

/// Defines the input boundary (use case contract) for deleting a ``Luggage`` entity.
protocol DeleteLuggageInputBoundary: Sendable {
    
    /// Deletes a ``Luggage`` entity with the given identifier.
    ///
    /// - Parameter id: The unique `UUID` of the ``Luggage`` to delete.
    /// - Throws: ``LuggageError/notFound`` if no matching luggage exists, or an error if the deletion fails.
    func deleteLuggage(_ id: UUID) async throws
    
}
