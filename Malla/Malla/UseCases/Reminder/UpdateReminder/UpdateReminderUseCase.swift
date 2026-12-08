//
//  UpdateReminderUseCase.swift
//  Malla
//
//  Created by Julio Sampaio on 02/12/26.
//

import Foundation

final class UpdateReminderUseCase: UpdateReminderInputBoundary, Sendable {
    private let reminderRepository: any ReminderRepository
    private let tripRepository: (any TripRepository)?
    private let notificationScheduler: (any NotificationSchedulerProtocol)?
    
    init(
        reminderRepository: any ReminderRepository,
        tripRepository: (any TripRepository)? = nil,
        notificationScheduler: (any NotificationSchedulerProtocol)? = nil
    ) {
        self.reminderRepository = reminderRepository
        self.tripRepository = tripRepository
        self.notificationScheduler = notificationScheduler
    }
    
    func updateReminder(request: UpdateReminderRequest) async throws -> ReminderResponse {
        let trimmedTitle = request.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            throw ReminderError.emptyTitle
        }
        
        let scheduledDate = combine(date: request.date, time: request.time)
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
    
    // TODO: faz isso ser uma função global
    private func combine(date: Date, time: Date) -> Date {
        let calendar = Calendar.current
        let dateComponents = calendar.dateComponents([.year, .month, .day], from: date)
        let timeComponents = calendar.dateComponents([.hour, .minute], from: time)
        
        var combined = DateComponents()
        combined.year = dateComponents.year
        combined.month = dateComponents.month
        combined.day = dateComponents.day
        combined.hour = timeComponents.hour
        combined.minute = timeComponents.minute
        
        return calendar.date(from: combined) ?? date
    }
}
