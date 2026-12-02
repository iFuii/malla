////
////  CreateReminderUseCase.swift
////  Malla
////
////  Created by Julio Sampaio on 30/11/26.
////


//struct ReminderResponse: Codable, Equatable, Sendable {
//    var id: UUID
//    var date: Date
//    var time: Date
//    var title: String
//    var reminderDescription: String
//    var tripID: UUID
//}
import Foundation

final class CreateReminderUseCase: CreateReminderInputBoundary, Sendable {
    
    func createReminder(reminder: CreateReminderRequest) async throws -> ReminderResponse {
        
        if (reminder.date < Date()) {
            throw ReminderError.dateNotAllowed
        }
        
        if (reminder.time < Date()) {
            throw ReminderError.dateNotAllowed
        }
        
        if (reminder.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) {
            throw ReminderError.emptyTitle
        }
        
        return ReminderResponse(
            id: reminder.id,
            date: reminder.date,
            time: reminder.time,
            title: reminder.title,
            tripID: reminder.tripID
        )
        
    }
}
