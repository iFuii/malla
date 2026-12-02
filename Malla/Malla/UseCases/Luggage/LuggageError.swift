//
//  LuggageError.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 30/11/26.
//
import Foundation

enum LuggageError: Error, Sendable, Equatable {
    case emptyName
    case notFound
    case emptyLitters
    case InvalidOccupation
    case InvalidID
}
