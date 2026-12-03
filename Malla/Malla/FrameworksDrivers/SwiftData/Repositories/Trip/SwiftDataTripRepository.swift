//
//  SwiftDataTripRepository.swift
//  Malla
//
//  Created by Julio Sampaio on 03/12/26.
//

import Foundation
import SwiftData

@ModelActor
actor SwiftDataTripRepository: TripRepository {
    func add(_ trip: Trip) async throws -> Trip {
        
        let trip = TripModel(
            id: trip.id,
            name: trip.name,
            date: trip.date,
            photo: trip.photoData ?? Data(),
            type: trip.type,
            duration: trip.duration,
            ufOrigin: trip.ufOrigin,
            ufDestination: trip.ufDestination,
            origin: trip.origin,
            destination: trip.destination
        )
        
        modelContext.insert(trip)
        try modelContext.save()
        
    }

    func delete(tripID: UUID) async throws {
        
        let tripID = tripID
        let descriptor = FetchDescriptor<TripModel>(
            predicate: #Predicate { $0.id == tripID }
        )
        
        guard let tripModel = try modelContext.fetch(descriptor).first else {
            throw TripError.notFound
        }

        modelContext.delete(tripModel)
        try modelContext.save()
    }

    func update(_ trip: Trip) async throws {
        <#code#>
    }

    func get() async throws -> [Trip] {
        <#code#>
    }

    
}
