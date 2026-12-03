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
    func add(_ trip: Trip) async throws {
        
        let trip = TripModel(
            id: trip.id,
            name: trip.name,
            date: trip.date,
            photo: trip.photoData ?? Data(),
            type: trip.type,
            duration: trip.duration,
            recurrence: trip.recurrence,
            ufOrigin: trip.ufOrigin,
            ufDestination: trip.ufDestination,
            origin: trip.origin,
            destination: trip.destination
        )
        
        modelContext.insert(trip)
        try modelContext.save()
        
        _ = try await get()
        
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

    func update(_ trip: Trip) async throws -> Trip {
        let targetID = trip.id
        let descriptor = FetchDescriptor<TripModel>(
            predicate: #Predicate { $0.id == targetID }
        )
        
        guard let tripModel = try modelContext.fetch(descriptor).first else {
            throw TripError.notFound
        }
        
        tripModel.name = trip.name
        tripModel.date = trip.date
        tripModel.photo = trip.photoData ?? Data()
        tripModel.type = trip.type
        tripModel.duration = trip.duration
        tripModel.recurrence = trip.recurrence
        tripModel.ufOrigin = trip.ufOrigin
        tripModel.ufDestination = trip.ufDestination
        tripModel.origin = trip.origin
        tripModel.destination = trip.destination
        
        try modelContext.save()
        
        return Trip(
            id: trip.id,
            name: trip.name,
            date: trip.date,
            photoData: trip.photoData ?? Data(),
            type: trip.type,
            duration: trip.duration,
            recurrence: trip.recurrence,
            ufOrigin: trip.ufOrigin,
            ufDestination: trip.ufDestination,
            origin: trip.origin,
            destination: trip.destination
        )
        

    }

    func get() async throws -> [Trip] {
        let descriptor = FetchDescriptor<TripModel>(
            sortBy: [SortDescriptor(\.date, order: .forward)]
        )
        
        let tripModels = try modelContext.fetch(descriptor)
        
        return tripModels.map { model in
            Trip(
                id: model.id,
                name: model.name,
                date: model.date,
                photoData: model.photo,
                type: model.type,
                duration: model.duration,
                recurrence: model.recurrence,
                ufOrigin: model.ufOrigin,
                ufDestination: model.ufDestination,
                origin: model.origin,
                destination: model.destination
            )
        }
    }

    
}
