//
//  SwiftDataTripRepository.swift
//  Malla
//
//  Created by Julio Sampaio on 03/12/26.
//

import Foundation
import SwiftData

/// SwiftData implementation of ``TripRepository``.
///
/// [CHANGED] The checklist is no longer written here. `checklistData` and `returnChecklistData`
/// were removed from ``TripModel`` — the items are rows in ``TripItemModel``, handled by
/// ``TripItemsRepository`` — so saving a trip no longer rewrites the whole checklist as JSON.
///
/// The mapping model ⇄ entity stays centralised in `makeModel`, `apply` and `makeEntity`, and
/// `create`/`update` keep persisting reminders, luggage and `isReturnCompleted`.
@ModelActor
actor SwiftDataTripRepository: TripRepository {

    // MARK: TripRepository

    func create(_ trip: Trip) async throws {
        let model = TripMapper.toModel(trip)
        modelContext.insert(model)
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

    func update(_ trip: Trip) async throws -> Trip {
        let targetID = trip.id
        let descriptor = FetchDescriptor<TripModel>(
            predicate: #Predicate { $0.id == targetID }
        )

        guard let tripModel = try modelContext.fetch(descriptor).first else {
            throw TripError.notFound
        }

        TripMapper.apply(trip, to: tripModel)
        synchronizeReminders(trip.reminders, for: tripModel)
        try modelContext.save()

        return trip
    }

    func get() async throws -> [Trip] {
        let descriptor = FetchDescriptor<TripModel>(
            sortBy: [SortDescriptor(\.date, order: .forward)]
        )

        return try modelContext.fetch(descriptor).map(TripMapper.toEntity)
    }

    // MARK: Reminders

    /// Synchronizes stored reminders with the updated entity list.
    private func synchronizeReminders(_ reminders: [Reminder], for trip: TripModel) {
        let requestedIDs = Set(reminders.map(\.id))
        let current = trip.reminders ?? []

        for model in current where !requestedIDs.contains(model.id) {
            modelContext.delete(model)
        }

        var byID = Dictionary(uniqueKeysWithValues: current.map { ($0.id, $0) })
        trip.reminders = reminders.map { reminder in
            if let model = byID.removeValue(forKey: reminder.id) {
                ReminderMapper.apply(reminder, to: model)
                return model
            }
            return ReminderMapper.toModel(reminder, trip: trip)
        }
    }
}
