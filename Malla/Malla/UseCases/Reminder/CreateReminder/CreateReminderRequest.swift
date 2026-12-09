//
//  CreateReminderRequest.swift
//  Malla
//
//  Created by Julio Sampaio on 29/11/26.
//

import Foundation

/// Input payload required to create a new trip reminder.
struct CreateReminderRequest: Sendable {
    /// Unique identifier assigned to the new reminder.
    var id: UUID = UUID()
    /// Scheduled calendar date for the reminder.
    var date: Date
    /// Scheduled wall-clock time for the reminder.
    var time: Date
    /// User-entered reminder title.
    var title: String
    /// Optional reminder description or notes.
    var reminderDescription: String?
    /// Identifier of the owning ``Trip``.
    var tripID: UUID
}
