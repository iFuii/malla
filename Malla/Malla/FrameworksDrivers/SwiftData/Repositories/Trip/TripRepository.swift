//
//  Untitled.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 27/11/26.
//

import Foundation

protocol TripRepository: Sendable {
    func create(_ trip: Trip) async throws
    func delete(tripID: UUID) async throws
    func update(_ trip: Trip) async throws -> Trip
    func get() async throws -> [Trip]
}

