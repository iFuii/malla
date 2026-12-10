//
//  LuggageError.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 30/11/26.
//
import Foundation

/// Defines domain errors that can occur during ``Luggage`` operations.
nonisolated enum LuggageError: Error, Sendable, Equatable, LocalizedError {
    /// The luggage name is empty or contains only whitespace.
    case emptyName
    
    /// The luggage name contains disallowed characters such as emojis or special symbols.
    case invalidCharacters
    
    /// No matching ``Luggage`` entity was found in the repository.
    case notFound
    
    /// The luggage capacity in liters was not provided or is invalid.
    case emptyLitters
    
    /// The occupation value is zero or negative.
    case InvalidOccupation
    
    /// Human-readable description of the luggage domain error.
    var errorDescription: String? {
        switch self {
        case .emptyName:
            return "The luggage name is empty or contains only whitespace."
        case .invalidCharacters:
            return "O nome da mala não pode conter emojis ou caracteres especiais."
        case .notFound:
            return "No matching luggage was found in the repository."
        case .emptyLitters:
            return "The luggage capacity in liters was not provided or is invalid."
        case .InvalidOccupation:
            return "The occupation value is zero or negative."
        }
    }
}
