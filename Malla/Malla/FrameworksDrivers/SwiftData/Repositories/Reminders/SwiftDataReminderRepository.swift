//
//  SwiftDataReminderRepository.swift
//  Malla
//
//  Created by Julio Sampaio on 30/11/26.
//

import Foundation
import SwiftData

/// SwiftData-backed ``ReminderRepository`` actor performing CRUD operations on ``ReminderModel``.
@ModelActor
actor SwiftDataReminderRepository: ReminderRepository {
    /// Persists a new reminder attached to its owning ``TripModel``.
    ///
    /// - Parameter reminder: Domain reminder entity to insert.
    /// - Returns: The persisted ``Reminder`` entity.
    /// - Throws: ``ReminderError/tripNotFound`` when no matching trip exists.
    func create(reminder: Reminder) async throws -> Reminder {
        let tripID = reminder.tripID
        let descriptor = FetchDescriptor<TripModel>(
            predicate: #Predicate { $0.id == tripID }
        )
        
        guard let tripModel = try modelContext.fetch(descriptor).first else {
            throw ReminderError.tripNotFound
        }
        
        let model = ReminderMapper.toModel(reminder, trip: tripModel)
        modelContext.insert(model)
        try modelContext.save()

        return ReminderMapper.toEntity(model)
    }

    /// Deletes the persisted reminder matching `id` and unlinks it from its owning trip.
    ///
    /// - Parameter id: Identifier of the reminder to delete.
    /// - Throws: ``ReminderError/reminderNotFound`` when no reminder exists for `id`.
    func delete(id: UUID) async throws {
        let targetID = id
        let descriptor = FetchDescriptor<ReminderModel>(
            predicate: #Predicate { $0.id == targetID }
        )

        guard let reminderModel = try modelContext.fetch(descriptor).first else {
            throw ReminderError.reminderNotFound
        }

        reminderModel.trip.reminders?.removeAll { $0.id == targetID }

        modelContext.delete(reminderModel)
        try modelContext.save()
    }

    /// Updates an existing persisted reminder with values from `reminder`.
    ///
    /// - Parameter reminder: Updated domain reminder entity.
    /// - Returns: The updated ``Reminder`` entity.
    /// - Throws: ``ReminderError/reminderNotFound`` when no reminder exists for `reminder.id`.
    func update(reminder: Reminder) async throws -> Reminder {
        let targetID = reminder.id
        let descriptor = FetchDescriptor<ReminderModel>(
            predicate: #Predicate { $0.id == targetID }
        )

        guard let reminderModel = try modelContext.fetch(descriptor).first else {
            throw ReminderError.reminderNotFound
        }

        ReminderMapper.apply(reminder, to: reminderModel)
        try modelContext.save()

        return ReminderMapper.toEntity(reminderModel)
    }
}
