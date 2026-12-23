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
    /// Saves a trip and, when requested by the planner, its checklist changes in one transaction.
    func update(_ trip: Trip, reconcilingChecklist: Bool, checklistEdits: ChecklistEdits?) async throws -> Trip
    /// Fetches all persisted trips.
    func get() async throws -> [Trip]
    /// Loads the trips and automatic checklist progress together for the trip cards.
    func getTripList() async throws -> TripListSnapshot
}

