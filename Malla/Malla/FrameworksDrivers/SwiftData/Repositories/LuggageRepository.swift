//
//  LugaggeRepository.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 27/11/26.
//

import Foundation
import SwiftData

protocol LuggageRepository: Sendable {
    func add(_ luggage: Luggage, ads: [PersistentIdentifier]) async throws
    func delete(id: UUID) async throws
    func updateName(luggageID: UUID, name: String) async throws
    func updateItens(luggageID: UUID, items: [PersistentIdentifier]) async throws
    func getLuggage(id: UUID) async throws -> Luggage?
    func getItensInLuggage(luggageID: UUID) async throws -> [LuggageItems]
}
