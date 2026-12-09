//
//  RemindeModel.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 27/11/26.
//

import Foundation
import SwiftData

/// SwiftData persistence model for a trip reminder linked to a ``TripModel``.
@Model
final class ReminderModel{
   
    /// Unique identifier matching ``Reminder/id``.
    var id: UUID
    /// Calendar day associated with the reminder.
    var date: Date
    /// Wall-clock time of day associated with the reminder.
    var time: Date
    /// User-facing reminder title.
    var title: String
    /// Optional reminder description or notes.
    var reminderDescription: String?
    /// Raw string representation of ``TripReminderOffset``, if configured.
    var offsetRawValue: String?
    /// Owning trip persistence model.
    var trip: TripModel
    
    /// Creates a persisted reminder model.
    ///
    /// - Parameters:
    ///   - id: Unique reminder identifier.
    ///   - date: Scheduled calendar day.
    ///   - time: Scheduled time of day.
    ///   - title: Reminder title.
    ///   - reminderDescription: Optional description text.
    ///   - trip: Owning ``TripModel``.
    ///   - offsetRawValue: Optional serialized ``TripReminderOffset`` raw value.
    init(
        id: UUID,
        date: Date,
        time: Date,
        title: String,
        reminderDescription: String? = nil,
        trip: TripModel,
        offsetRawValue: String? = nil
    ) {
        self.id = id
        self.date = date
        self.time = time
        self.title = title
        self.reminderDescription = reminderDescription
        self.trip = trip
        self.offsetRawValue = offsetRawValue
    }
    
}
