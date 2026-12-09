//
//  ReminderResponse.swift
//  Malla
//
//  Created by Julio Sampaio on 29/11/26.
//

import Foundation

/// Output DTO returned by reminder creation and update use cases.
nonisolated struct ReminderResponse: Codable, Equatable, Sendable {
    /// Unique reminder identifier.
    var id: UUID
    /// Scheduled calendar date.
    var date: Date
    /// Scheduled time of day.
    var time: Date
    /// Sanitized reminder title.
    var title: String
    /// Optional reminder description.
    var reminderDescription: String?
    /// Identifier of the owning ``Trip``.
    var tripID: UUID
}
