//
//  EmptyTripRepository.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 30/11/26.
//

import Foundation

struct EmptyTripRepository: TripRepository {

    func create(_ trip: Trip) async throws {
        // Implementação temporária: não salva a viagem.
    }

    func delete(tripID: UUID) async throws {
        // Implementação temporária.
    }

    func update(_ trip: Trip) async throws -> Trip{
       
        return trip
    }

    func get() async throws -> [Trip] {
        return []
    }
}
