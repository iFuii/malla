//
//  Untitled.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 27/11/26.
//

import Foundation

/// Domain persistence interface for ``Trip`` entities.
protocol TripRepository: Sendable {
    /// Inserts a new trip into storage.
    func create(_ trip: Trip) async throws
    /// Deletes the trip matching `tripID`.
    func delete(tripID: UUID) async throws
    /// Updates an existing trip and returns the persisted entity.
    func update(_ trip: Trip) async throws -> Trip
    /// Fetches all persisted trips.
    func get() async throws -> [Trip]
}

