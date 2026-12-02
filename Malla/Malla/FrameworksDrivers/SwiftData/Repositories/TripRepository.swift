//
//  Untitled.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 27/11/26.
//

import Foundation

protocol TripRepository: Sendable {
    func add(_ trip: Trip) async throws
    func delete(tripID: UUID) async throws
    func deleteAllReminders(_ reminders: [Reminder]) async throws
    func update(_ trip: Trip) async throws
    func get() async throws -> [Trip]
}

