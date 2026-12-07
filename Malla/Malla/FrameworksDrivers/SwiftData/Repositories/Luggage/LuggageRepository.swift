//
//  LugaggeRepository.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 27/11/26.
//

import Foundation

protocol LuggageRepository: Sendable {
    func add(_ luggage: Luggage) async throws
    func delete(id: UUID) async throws
    func update(_ luggage: Luggage) async throws
    func getAllLuggages() async throws -> [Luggage]?
    func getLuggage(id: UUID) async throws -> Luggage?
}
