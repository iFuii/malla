//
//  SwiftDataReminderRepository.swift
//  Malla
//
//  Created by Julio Sampaio on 30/11/26.
//

import Foundation
import SwiftData

@ModelActor
actor SwiftDataReminderRepository: ReminderRepository {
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
