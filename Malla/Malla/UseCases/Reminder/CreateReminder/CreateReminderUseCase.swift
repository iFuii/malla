////
////  CreateReminderUseCase.swift
////  Malla
////
////  Created by Julio Sampaio on 30/11/26.
////

import Foundation

final class CreateReminderUseCase: CreateReminderInputBoundary, Sendable {
    
    private let reminderRepository: any ReminderRepository
    private let tripRepository: any TripRepository
    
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
    
    init(reminderRepository: any ReminderRepository, tripRepository: any TripRepository) {
        self.reminderRepository = reminderRepository
        self.tripRepository = tripRepository
    }
    
    func createReminder(reminder: CreateReminderRequest) async throws -> ReminderResponse {
        
        let trimmedTitle = reminder.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            throw ReminderError.emptyTitle
        }
        
        let scheduledDate = combine(date: reminder.date, time: reminder.time)
        guard scheduledDate >= Date.now else {
            throw ReminderError.dateNotAllowed
        }

        let trips = try await tripRepository.get()
        guard trips.contains(where: { $0.id == reminder.tripID }) else {
            throw ReminderError.tripNotFound
        }
        
        let reminderEntity = Reminder(
            id: reminder.id,
            date: reminder.date,
            time: reminder.time,
            title: trimmedTitle,
            reminderDescription: reminder.reminderDescription ?? "",
            tripID: reminder.tripID
        )
        
        let savedReminder = try await reminderRepository.create(reminder: reminderEntity)

        
        return ReminderResponse(
            id: savedReminder.id,
            date: savedReminder.date,
            time: savedReminder.time,
            title: savedReminder.title,
            tripID: savedReminder.tripID
        )
        
    }
    
    
    
}
