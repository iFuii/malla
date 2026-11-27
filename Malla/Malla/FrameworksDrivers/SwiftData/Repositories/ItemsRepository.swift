//
//  ItemsRepository.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 27/11/26.
//

import Foundation

protocol ItemsRepository: Sendable {
    func add(item: CreateItemRequest)
    func delete(id: UUID)
    func update(number Items: Int)
    func getItems() -> GetItensResponse
}
