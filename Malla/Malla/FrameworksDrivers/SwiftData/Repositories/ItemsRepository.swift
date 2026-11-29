//
//  ItemsRepository.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 27/11/26.
//

import Foundation

protocol ItemsRepository: Sendable {
    func add(_ item: Item) async throws
    func delete(id: UUID) async throws
    func updateQuantity(id: UUID, quantity: Int) async throws
    func getItems() async throws -> [Item]
}
