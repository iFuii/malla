//
//  UpdateReminderUseCase.swift
//  Malla
//
//  Created by Julio Sampaio on 02/12/26.
//

import Foundation

/// Validates reminder edits, persists changes, and reschedules or cancels local notifications.
final class UpdateReminderUseCase: UpdateReminderInputBoundary, Sendable {
    private let reminderRepository: any ReminderRepository
    private let tripRepository: (any TripRepository)?
    private let notificationScheduler: (any NotificationSchedulerProtocol)?
    
    /// Creates the update reminder use case.
    ///
    /// - Parameters:
    ///   - reminderRepository: Persistence boundary for reminders.
    ///   - tripRepository: Optional trip repository used to resolve destination names for alerts.
    ///   - notificationScheduler: Optional notification scheduler for rescheduling alerts.
    init(
        reminderRepository: any ReminderRepository,
        tripRepository: (any TripRepository)? = nil,
        notificationScheduler: (any NotificationSchedulerProtocol)? = nil
    ) {
        self.reminderRepository = reminderRepository
        self.tripRepository = tripRepository
        self.notificationScheduler = notificationScheduler
    }
    
    /// Validates `request`, updates the reminder in storage, and synchronizes its notification.
    ///
    /// - Parameter request: Updated reminder details.
    /// - Returns: A ``ReminderResponse`` containing the saved reminder fields.
    /// - Throws: ``ReminderError/emptyTitle`` or ``ReminderError/dateNotAllowed`` on invalid input.
    func updateReminder(request: UpdateReminderRequest) async throws -> ReminderResponse {
        let trimmedTitle = request.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            throw ReminderError.emptyTitle
        }
        
        let scheduledDate = ReminderDateComposer.combine(date: request.date, time: request.time)
        let isPast = Calendar.current.compare(
            scheduledDate,
            to: .now,
            toGranularity: .minute
        ) == .orderedAscending
        
        guard !isPast else {
            throw ReminderError.dateNotAllowed
        }
        
        let entity = Reminder(
            id: request.id,
            date: request.date,
            time: request.time,
            title: trimmedTitle,
            reminderDescription: request.reminderDescription,
            tripID: request.tripID
        )
        
        let updatedReminder = try await reminderRepository.update(reminder: entity)

        if let notificationScheduler {
            if updatedReminder.offset == TripReminderOffset.none {
                await notificationScheduler.cancelNotifications(for: [updatedReminder.id])
            } else {
                let destination = try? await tripRepository?
                    .get()
                    .first(where: { $0.id == updatedReminder.tripID })?
                    .destination
                let granted = await notificationScheduler.requestAuthorizationIfNeeded()
                if granted {
                    await notificationScheduler.scheduleNotification(
                        for: updatedReminder,
                        tripDestination: destination
                    )
                }
            }
        }
        
        return ReminderResponse(
            id: updatedReminder.id,
            date: updatedReminder.date,
            time: updatedReminder.time,
            title: updatedReminder.title,
            reminderDescription: updatedReminder.reminderDescription,
            tripID: updatedReminder.tripID
        )
    }
}
