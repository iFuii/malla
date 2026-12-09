//
//  UpdateReminderResponse.swift
//  Malla
//
//  Created by Julio Sampaio on 29/11/26.
//

import Foundation

/// Output DTO containing updated reminder fields.
nonisolated struct UpdateReminderResponse: Codable, Equatable, Sendable {
    /// Identifier of the updated reminder.
    var id: UUID
    /// Updated calendar date.
    var date: Date
    /// Updated wall-clock time.
    var time: Date
    /// Updated sanitized title.
    var title: String
    /// Updated description text.
    var reminderDescription: String
}
