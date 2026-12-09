//
//  DeleteReminderInputBoundary.swift
//  Malla
//
//  Created by Julio Sampaio on 02/12/26.
//

import Foundation

/// Input boundary for deleting a persisted reminder and cancelling its pending notification.
protocol DeleteReminderInputBoundary: Sendable {
    /// Deletes the reminder matching `id` and cancels any scheduled notification for it.
    ///
    /// - Parameter id: Identifier of the reminder to delete.
    func deleteReminder(id: UUID) async throws
}
