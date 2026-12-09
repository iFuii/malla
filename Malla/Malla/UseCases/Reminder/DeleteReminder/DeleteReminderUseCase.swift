//
//  DeleteReminderUseCase.swift
//  Malla
//
//  Created by Julio Sampaio on 02/12/26.
//

import Foundation

final class DeleteReminderUseCase: DeleteReminderInputBoundary, Sendable {
    private let reminderRepository: any ReminderRepository
    private let notificationScheduler: (any NotificationSchedulerProtocol)?
    
    init(
        reminderRepository: any ReminderRepository,
        notificationScheduler: (any NotificationSchedulerProtocol)? = nil
    ) {
        self.reminderRepository = reminderRepository
        self.notificationScheduler = notificationScheduler
    }
    
    func deleteReminder(id: UUID) async throws {
        try await reminderRepository.delete(id: id)
        await notificationScheduler?.cancelNotifications(for: [id])
    }

    
}
