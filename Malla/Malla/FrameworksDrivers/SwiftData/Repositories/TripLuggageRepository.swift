//
//  TripLuggageRepository.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 30/11/26.
//
import Foundation

protocol TripLuggageRepository: Sendable {
    func add(_ luggage: Luggage) async throws
    func delete(id: UUID) async throws
    func update(_ luggage: Luggage) async throws
    func deleteAll(luggageId: UUID) async throws
    func get(luggageIDs: UUID) async throws
}
