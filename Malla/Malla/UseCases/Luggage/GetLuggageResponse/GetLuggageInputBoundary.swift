//
//  GetLuggageInputBoundary.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 02/12/26.
//
import Foundation

protocol GetLuggageInputBoundary: Sendable {
    func getAllLuggages() async throws -> [Luggage]?
}
