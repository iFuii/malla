//
//  CreateReminderInputBoundary.swift
//  Malla
//
//  Created by Julio Sampaio on 30/11/26.
//

import Foundation

/// Input boundary for creating and scheduling a trip reminder.
protocol CreateReminderInputBoundary: Sendable {
    /// Validates, persists, and optionally schedules a local notification for a reminder.
    ///
    /// - Parameter reminder: Reminder creation payload.
    /// - Returns: A ``ReminderResponse`` representing the saved reminder.
    func createReminder(reminder: CreateReminderRequest) async throws -> ReminderResponse
    
    
}
