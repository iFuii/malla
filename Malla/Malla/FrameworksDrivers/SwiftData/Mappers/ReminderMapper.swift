//
//  ReminderMapper.swift
//  Malla
//

import Foundation

/// Translates between the pure domain ``Reminder`` entity and the SwiftData ``ReminderModel``.
nonisolated enum ReminderMapper {

    /// Maps a persisted ``ReminderModel`` into a pure domain ``Reminder`` value.
    ///
    /// - Parameter model: SwiftData reminder model read from the store.
    /// - Returns: A domain ``Reminder`` entity.
    static func toEntity(_ model: ReminderModel) -> Reminder {
        Reminder(
            id: model.id,
            date: model.date,
            time: model.time,
            title: model.title,
            reminderDescription: model.reminderDescription ?? "",
            tripID: model.trip.id,
            offset: model.offsetRawValue.flatMap(TripReminderOffset.init(rawValue:))
        )
    }

    /// Creates a new ``ReminderModel`` linked to the given owning ``TripModel``.
    ///
    /// - Parameters:
    ///   - entity: Domain reminder to convert.
    ///   - trip: Owning SwiftData trip model.
    /// - Returns: A newly instantiated ``ReminderModel``.
    static func toModel(_ entity: Reminder, trip: TripModel) -> ReminderModel {
        ReminderModel(
            id: entity.id,
            date: entity.date,
            time: entity.time,
            title: entity.title,
            reminderDescription: entity.reminderDescription,
            trip: trip,
            offsetRawValue: entity.offset?.rawValue
        )
    }

    /// Copies mutable fields from a domain ``Reminder`` onto an existing ``ReminderModel``.
    ///
    /// - Parameters:
    ///   - entity: Updated domain reminder values.
    ///   - model: Managed SwiftData model to update in place.
    static func apply(_ entity: Reminder, to model: ReminderModel) {
        model.date = entity.date
        model.time = entity.time
        model.title = entity.title
        model.reminderDescription = entity.reminderDescription
        model.offsetRawValue = entity.offset?.rawValue
    }
}
