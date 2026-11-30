//
//  EmptyTripRepository.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 30/11/26.
//

import Foundation

struct EmptyTripRepository: TripRepository {

    func add(_ trip: Trip) async throws {
        // Implementação temporária: não salva a viagem.
    }

    func delete(tripID: UUID) async throws {
        // Implementação temporária.
    }

    func deleteAllReminders(_ reminders: [Reminder]) async throws {
        // Implementação temporária.
    }

    func update(_ trip: Trip) async throws {
        // Implementação temporária.
    }

    func get() async throws -> [Trip] {
        return []
    }
}
