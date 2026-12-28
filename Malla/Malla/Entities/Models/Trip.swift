//
//  Trip.swift
//  Malla
//
//  Created by Julio Sampaio on 27/11/26.
//

import Foundation

/// A planned trip with its itinerary, bags, reminders and completion state.
///
/// ``isReturnCompleted`` controls whether the trip appears under completed trips.
/// ``isChecklistManuallyCompleted`` records the user's decision to finish packing.
/// The checklist items are stored separately through ``TripItemsRepository``.
nonisolated struct Trip: Identifiable, Equatable, Sendable {

    let id: UUID
    var name: String
    var date: Date
    var ufPicture: UFModel
    var type: TripType
    var duration: Int
    var recurrence: RecurrenceModel?
    var ufOrigin: UFModel
    var ufDestination: UFModel
    var origin: String
    var destination: String

    /// Identifiers of the luggages chosen for this trip.
    var luggageIDs: [UUID]
    /// Identifier of the last deleted luggage available for item recovery.
    let lastDeletedLuggageID: UUID?

    /// Original name of the last deleted luggage.
    let lastDeletedLuggageName: String?
    /// Reminders filled in the planning form (saved together with the trip).
    var reminders: [Reminder]
    /// Pauses all alerts for this trip without deleting individual reminders.
    var remindersEnabled: Bool
    /// Whether the trip has been completed (the "Concluídas" tab).
    var isReturnCompleted: Bool
    /// Whether the trip has a return leg (`true`) or is outbound only (`false`).
    var isRoundTrip: Bool
    /// Whether the user explicitly completed the packing checklist,
    /// even when some items remain unchecked.
    var isChecklistManuallyCompleted: Bool
    
    init(
        id: UUID = UUID(),
        name: String,
        date: Date,
        ufPicture: UFModel,
        type: TripType,
        duration: Int,
        recurrence: RecurrenceModel? = nil,
        ufOrigin: UFModel,
        ufDestination: UFModel,
        origin: String,
        destination: String,
        luggageIDs: [UUID] = [],
        lastDeletedLuggageID: UUID? = nil,
        lastDeletedLuggageName: String? = nil,
        reminders: [Reminder] = [],
        remindersEnabled: Bool? = nil,
        isReturnCompleted: Bool = false,
        isRoundTrip: Bool = true,
        isChecklistManuallyCompleted: Bool = false
    ) {
        self.id = id
        self.name = name
        self.date = date
        self.ufPicture = ufPicture
        self.type = type
        self.duration = duration
        self.recurrence = recurrence
        self.ufOrigin = ufOrigin
        self.ufDestination = ufDestination
        self.origin = origin
        self.destination = destination
        self.luggageIDs = luggageIDs
        self.lastDeletedLuggageID = lastDeletedLuggageID
        self.lastDeletedLuggageName = lastDeletedLuggageName
        self.reminders = reminders
        self.remindersEnabled = remindersEnabled ?? !reminders.isEmpty
        self.isReturnCompleted = isReturnCompleted
        self.isRoundTrip = isRoundTrip
        self.isChecklistManuallyCompleted = isChecklistManuallyCompleted
    }

    // MARK: Trip rules

    /// Only enabled reminders can request notification access or schedule alerts.
    var activeReminders: [Reminder] {
        remindersEnabled ? reminders.filter { $0.offset != TripReminderOffset.none } : []
    }

    /// The itinerary selected during planning, independent of checklist progress.
    var way: WayTypeModel { isRoundTrip ? .roundTrip : .goWay }

    var endDate: Date {
        Calendar.current.date(byAdding: .day, value: max(duration - 1, 0), to: date) ?? date
    }

    var nights: Int { max(duration - 1, 0) }
}
