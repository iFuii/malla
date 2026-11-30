//
//  TripItemRepository.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 30/11/26.
//
import Foundation

protocol TripItemRepository: Sendable {
    func add(_ items: LuggageItems) async throws
    func delete(id: UUID) async throws
    func update(_ items: LuggageItems) async throws
}
