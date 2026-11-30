//
//  LugaggeRepository.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 27/11/26.
//

import Foundation

protocol LugaggeRepository: Sendable {
    func add(_ luggage: Luggage) async throws
    func delete(id: UUID) async throws
    func updateName(lugaggeID: UUID, name: String) async throws
    func updateItens(lugaggeID: UUID, itens: [LuggageItems]) async throws
    func getLugagge(id: UUID) async throws -> Luggage?
    func getItensInLugagge(lugaggeID: UUID) async throws -> [LuggageItems]
}
