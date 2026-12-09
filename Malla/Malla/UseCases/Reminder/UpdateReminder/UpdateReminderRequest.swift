//
//  UpdateReminderRequest.swift
//  Malla
//
//  Created by Julio Sampaio on 29/11/26.
//

import Foundation

/// Input payload for updating an existing reminder.
struct UpdateReminderRequest: Sendable {
    /// Identifier of the reminder being updated.
    var id: UUID
    /// Updated calendar date.
    var date: Date
    /// Updated wall-clock time.
    var time: Date
    /// Updated title text.
    var title: String
    /// Updated description text.
    var reminderDescription: String
    /// Identifier of the owning ``Trip``.
    var tripID: UUID
}
