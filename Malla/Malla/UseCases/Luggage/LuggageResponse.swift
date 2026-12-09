//
//  LugaggeResponse.swift
//  Malla
//
//  Created by Julio Sampaio on 29/11/26.
//

import Foundation

/// A response payload representing a ``Luggage`` entity returned by a use case.
///
/// `LuggageResponse` carries the resulting luggage data back to the presentation layer
/// after operations such as creating or updating a ``Luggage``.
nonisolated struct LuggageResponse: Sendable {
    let id: UUID
    let name: String
    let liters: LitersModel
    let occupation: Double
}
