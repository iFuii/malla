//
//  TripLuggageRepository.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 30/11/26.
//
import Foundation

/// Domain persistence interface for ``TripLuggage`` entities.
protocol TripLuggageRepository: Sendable {
    /// Inserts a new trip luggage into storage.
    func add(_ luggage: TripLuggage) async throws
    /// Deletes trip luggages matching `luggageId`.
    func delete(luggageId: [UUID]) async throws
    /// Updates an existing trip luggage in storage.
    func update(_ luggage: TripLuggage) async throws
    /// Fetches a single trip luggage by identifier, or `nil` if absent.
    func get(luggageIDs: UUID) async throws -> TripLuggage?
    /// Returns whether a trip with the given identifier exists in storage.
    func tripExists(id: UUID) async throws -> Bool

}
