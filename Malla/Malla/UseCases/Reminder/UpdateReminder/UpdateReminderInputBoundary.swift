//
//  UpdateReminderInputBoundary.swift
//  Malla
//
//  Created by Julio Sampaio on 02/12/26.
//

import Foundation

/// Input boundary for updating an existing reminder and resynchronizing its notification.
protocol UpdateReminderInputBoundary: Sendable {
    /// Validates and persists changes to an existing reminder.
    ///
    /// - Parameter request: Updated reminder payload.
    /// - Returns: A ``ReminderResponse`` with the persisted values.
    func updateReminder(request: UpdateReminderRequest) async throws -> ReminderResponse
}
