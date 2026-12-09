//
//  CreateTripUseCase.swift
//  Malla
//
//  Created by Julio Sampaio on 03/12/26.
//

import Foundation

/// Validates and persists a new ``Trip``, then schedules local notifications for its active reminders.
final class CreateTripUseCase: CreateTripInputBoundary, Sendable {
    
    private let reminderRepository: any ReminderRepository
    private let tripRepository: any TripRepository
    private let notificationScheduler: (any NotificationSchedulerProtocol)?
    
    init(
        reminderRepository: any ReminderRepository,
        tripRepository: any TripRepository,
        notificationScheduler: (any NotificationSchedulerProtocol)? = nil
    ) {
        self.reminderRepository = reminderRepository
        self.tripRepository = tripRepository
        self.notificationScheduler = notificationScheduler
    }
    
    private func combine(date: Date) -> Date {
        let calendar = Calendar.current
        let dateComponents = calendar.dateComponents([.year, .month, .day], from: date)
        
        var combined = DateComponents()
        combined.year = dateComponents.year
        combined.month = dateComponents.month
        combined.day = dateComponents.day
        
        return calendar.date(from: combined) ?? date
    }
    
    func createTrip(_ trip: Trip) async throws {
        let trimmedTitle = trip.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            throw TripError.emptyName
        }
        
        // [CORREÇÃO] compara dia com dia (hoje é permitido).
        let scheduledDate = combine(date: trip.date)
        guard scheduledDate >= Calendar.current.startOfDay(for: Date.now) else {
            throw TripError.dateNotAllowed
        }
        
        // [CORREÇÃO] preserva id + campos novos; só normaliza o nome.
        var tripEntity = trip
        tripEntity.name = trimmedTitle
        
        try await tripRepository.create(tripEntity)

        let activeReminders = tripEntity.reminders.filter { $0.offset != TripReminderOffset.none }
        if !activeReminders.isEmpty, let notificationScheduler {
            let granted = await notificationScheduler.requestAuthorizationIfNeeded()
            if granted {
                await notificationScheduler.scheduleNotifications(
                    for: activeReminders,
                    tripDestination: tripEntity.destination
                )
            }
        }
    }
}
