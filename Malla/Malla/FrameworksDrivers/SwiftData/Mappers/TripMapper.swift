//
//  TripMapper.swift
//  Malla
//

import Foundation

/// Translates between the pure domain ``Trip`` entity and the SwiftData ``TripModel``.
nonisolated enum TripMapper {

    /// Maps a persisted ``TripModel`` into a pure domain ``Trip`` value.
    ///
    /// - Parameter model: SwiftData trip model read from the store.
    /// - Returns: A domain ``Trip`` entity with its reminders and luggage identifiers.
    static func toEntity(_ model: TripModel) -> Trip {
        Trip(
            id: model.id,
            name: model.name,
            date: model.date,
            ufPicture: model.UFPicture,
            type: model.type,
            duration: model.duration,
            recurrence: model.recurrence,
            ufOrigin: model.ufOrigin,
            ufDestination: model.ufDestination,
            origin: model.origin,
            destination: model.destination,
            luggageIDs: model.luggage ?? [],
            lastDeletedLuggageID: model.lastDeletedLuggageID,
            lastDeletedLuggageName: model.lastDeletedLuggageName,
            reminders: (model.reminders ?? []).map(ReminderMapper.toEntity),
            remindersEnabled: model.remindersEnabled,
            isReturnCompleted: model.isReturnCompleted ?? false,
            isRoundTrip: model.isRoundTrip ?? true,
            // Older saves may still be marked complete after losing their last bag.
            isChecklistManuallyCompleted: model.luggage?.isEmpty == false && model.isChecklistManuallyCompleted == true
        )
    }

    /// Creates a new ``TripModel`` populated from a domain ``Trip`` entity.
    ///
    /// - Parameter entity: Domain trip to convert.
    /// - Returns: A newly instantiated ``TripModel`` including mapped reminders.
    static func toModel(_ entity: Trip) -> TripModel {
        let model = TripModel(
            id: entity.id,
            name: entity.name,
            date: entity.date,
            UFPicture: entity.ufPicture,
            type: entity.type,
            luggage: entity.luggageIDs,
            duration: entity.duration,
            recurrence: entity.recurrence,
            ufOrigin: entity.ufOrigin,
            ufDestination: entity.ufDestination,
            origin: entity.origin,
            destination: entity.destination,
            isReturnCompleted: entity.isReturnCompleted,
            isRoundTrip: entity.isRoundTrip,
            isChecklistManuallyCompleted: entity.isChecklistManuallyCompleted
        )
        model.remindersEnabled = entity.remindersEnabled
        model.usesLegacyReturnItems = false
        model.reminders = entity.reminders.map { ReminderMapper.toModel($0, trip: model) }
        return model
    }

    /// Copies mutable scalar fields from a domain ``Trip`` onto an existing ``TripModel``.
    ///
    /// - Parameters:
    ///   - entity: Updated domain trip values.
    ///   - model: Managed SwiftData model to update in place.
    static func apply(_ entity: Trip, to model: TripModel) {
        model.name = entity.name
        model.date = entity.date
        model.UFPicture = entity.ufPicture
        model.type = entity.type
        model.duration = entity.duration
        model.recurrence = entity.recurrence
        model.ufOrigin = entity.ufOrigin
        model.ufDestination = entity.ufDestination
        model.origin = entity.origin
        model.destination = entity.destination
        model.luggage = entity.luggageIDs
        model.isReturnCompleted = entity.isReturnCompleted
        model.isRoundTrip = entity.isRoundTrip
        model.remindersEnabled = entity.remindersEnabled
        model.isChecklistManuallyCompleted = entity.isChecklistManuallyCompleted
        
    }
}
