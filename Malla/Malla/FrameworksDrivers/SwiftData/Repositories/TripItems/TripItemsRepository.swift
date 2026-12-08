//
//  TripItemsModel.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 02/12/26.
//
import Foundation

protocol TripItemsRepository: Sendable {
    func create(_ item: Items,luggage id: UUID) async throws
    func delete(item ids: [UUID], luggage id: UUID) async throws
    func updateQuantity(id: UUID, quantity: Int) async throws
    func getItems(ids: [UUID]) async throws -> [Items]
    func getItems(luggage id: UUID) async throws -> [Items]
}
