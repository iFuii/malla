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
/// Plan edits save the trip, reminders and the active checklist together.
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

    func update(_ trip: Trip, reconcilingChecklist: Bool = false,
                checklistEdits: ChecklistEdits? = nil) async throws -> Trip {
        let targetID = trip.id
        let descriptor = FetchDescriptor<TripModel>(
            predicate: #Predicate { $0.id == targetID }
        )

        guard let tripModel = try modelContext.fetch(descriptor).first else {
            throw TripError.notFound
        }

        do {
            var updated = trip
            var recoveredIDs = Set<UUID>()
            if let edits = checklistEdits, edits.hasItemChanges {
                guard edits.luggageIDs == trip.luggageIDs else { throw TripError.invalidData }
                recoveredIDs = try ChecklistStorage(modelContext: modelContext).apply(edits, to: tripModel)
                if !edits.additions.isEmpty || edits.recovery != nil {
                    updated.isChecklistManuallyCompleted = false
                }
            }
            if updated.luggageIDs.isEmpty {
                // Preserve the active list and its rows for a later reattachment.
                _ = try ChecklistStorage(modelContext: modelContext).resolveChecklistSource(for: tripModel)
                updated.isChecklistManuallyCompleted = false
            } else if reconcilingChecklist {
                try reconcileChecklist(for: &updated, previous: tripModel,
                                       removed: checklistEdits?.removals ?? [], recoveredIDs: recoveredIDs)
            }
            TripMapper.apply(updated, to: tripModel)
            synchronizeReminders(updated.reminders, for: tripModel)
            try modelContext.save()
            return TripMapper.toEntity(tripModel)
        } catch {
            modelContext.rollback()
            throw error
        }
    }

    /// Read the source before replacing the bag IDs. Reuse the original rows so their
    /// identifiers, checked states and unrelated trips sharing the bags stay intact.
    private func reconcileChecklist(for trip: inout Trip, previous: TripModel,
                                    removed: Set<UUID>, recoveredIDs: Set<UUID>) throws {
        let storage = ChecklistStorage(modelContext: modelContext)
        let isReturn = try storage.resolveChecklistSource(for: previous)
        let ids = Set(previous.luggage ?? []).union(trip.luggageIDs)
        let bags = try storage.getLuggages(by: Array(ids))
        let tripID = trip.id
        let rows = bags.flatMap { $0.items ?? [] }.filter {
            !removed.contains($0.id) && ($0.tripID ?? $0.trip?.id) == tripID && $0.isReturn == isReturn
        }
        let changes = ReconcileChecklistUseCase().execute(
            previous: TripMapper.toEntity(previous),
            revised: trip,
            items: rows.map(TripItemMapper.toEntity),
            isLegacyReturn: isReturn,
            excludedIDs: Set(previous.excludedChecklistIDs ?? []),
            recoveredItemIDs: recoveredIDs
        )
        previous.excludedChecklistIDs = changes.excludedIDs.sorted()
        if !changes.inserts.isEmpty { trip.isChecklistManuallyCompleted = false }

        var destinations = Dictionary(bags.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for id in trip.luggageIDs where destinations[id] == nil {
            destinations[id] = try storage.resolveOrCreateLuggage(by: id)
        }
        for row in rows where changes.deletions.contains(row.id) {
            modelContext.delete(row)
        }
        let rowsByID = Dictionary(rows.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for item in changes.updates {
            guard let row = rowsByID[item.id],
                  let id = item.luggageID, let bag = destinations[id] else {
                throw ItemsUseCaseError.notFound
            }
            row.catalogID = item.catalogID
            row.quantity = item.quantity
            row.isQuantityEdited = item.isQuantityEdited
            row.luggage = bag
        }
        for item in changes.inserts {
            guard let id = item.luggageID, let bag = destinations[id] else {
                throw ItemsUseCaseError.notFound
            }
            let row = TripItemMapper.toModel(item)
            modelContext.insert(row)
            row.luggage = bag
            row.trip = previous
        }
    }

    func getTripList() async throws -> TripListSnapshot {
        let trips = try fetchTrips()
        let storage = ChecklistStorage(modelContext: modelContext)
        let rows = try storage.activeChecklistRows(for: trips)
        let checked = rows.compactMap { id, items in
            !items.isEmpty && items.allSatisfy(\.isChecked) ? id : nil
        }
        return TripListSnapshot(trips: trips.map(TripMapper.toEntity), fullyCheckedTripIDs: Set(checked))
    }

    func get() async throws -> [Trip] {
        try fetchTrips().map(TripMapper.toEntity)
    }

    private func fetchTrips() throws -> [TripModel] {
        let descriptor = FetchDescriptor<TripModel>(
            sortBy: [SortDescriptor(\.date, order: .forward)]
        )

        return try modelContext.fetch(descriptor)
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
