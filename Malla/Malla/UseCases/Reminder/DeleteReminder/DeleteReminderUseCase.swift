//
//  DeleteReminderUseCase.swift
//  Malla
//
//  Created by Julio Sampaio on 02/12/26.
//

import Foundation

/// Deletes a reminder from storage and cancels its associated local notification.
final class DeleteReminderUseCase: DeleteReminderInputBoundary, Sendable {
    private let reminderRepository: any ReminderRepository
    private let notificationScheduler: (any NotificationSchedulerProtocol)?
    
    /// Creates the delete reminder use case.
    ///
    /// - Parameters:
    ///   - reminderRepository: Persistence boundary for reminders.
    ///   - notificationScheduler: Optional notification scheduler used to cancel pending alerts.
    init(
        reminderRepository: any ReminderRepository,
        notificationScheduler: (any NotificationSchedulerProtocol)? = nil
    ) {
        self.reminderRepository = reminderRepository
        self.notificationScheduler = notificationScheduler
    }
    
    /// Deletes the reminder with `id` and cancels its pending notification if present.
    ///
    /// - Parameter id: Identifier of the reminder to delete.
    func deleteReminder(id: UUID) async throws {
        try await reminderRepository.delete(id: id)
        await notificationScheduler?.cancelNotifications(for: [id])
    }

    
}
