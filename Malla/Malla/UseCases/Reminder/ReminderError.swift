//
//  CreateReminderError.swift
//  Malla
//
//  Created by Julio Sampaio on 30/11/26.
//

import Foundation

/// Domain errors thrown during reminder validation and persistence operations.
enum ReminderError: Error, Equatable, Sendable {
    /// Reminder title is empty or whitespace-only.
    case emptyTitle
    /// Owning trip could not be found.
    case tripNotFound
    /// Reminder date exceeds the trip end date.
    case reminderAfterTripEnd
    /// Underlying persistence failure.
    case storageFailure
    /// Target reminder could not be found.
    case reminderNotFound
    /// Combined reminder date and time is in the past.
    case dateNotAllowed
    /// Generic missing record error.
    case notFound
}
