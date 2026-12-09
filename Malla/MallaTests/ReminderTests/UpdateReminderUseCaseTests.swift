//
//  UpdateReminderUseCaseTests.swift
//  MallaTests
//

import Foundation
import Testing
@testable import Malla

/// Unit tests for ``UpdateReminderUseCase`` covering validation, updates, and error handling.
struct UpdateReminderUseCaseTests {
    
    private func makeSUT() -> (
        sut: UpdateReminderUseCase,
        reminderRepo: ReminderUseCaseMocks
    ) {
        let reminderRepo = ReminderUseCaseMocks()
        let sut = UpdateReminderUseCase(reminderRepository: reminderRepo)
        return (sut, reminderRepo)
    }
    
    @Test("It should update a reminder and return the updated response")
    func updateSuccess() async throws {
        let (sut, reminderRepo) = makeSUT()
        let futureDate = Calendar.current.date(byAdding: .hour, value: 2, to: .now)!
        let reminderID = UUID()
        let tripID = UUID()
        
        let request = UpdateReminderRequest(
            id: reminderID,
            date: futureDate,
            time: futureDate,
            title: "  Confirmar transfer  ",
            reminderDescription: "Motorista aguarda no portão 2",
            tripID: tripID
        )
        
        let response = try await sut.updateReminder(request: request)
        let updatedReminders = await reminderRepo.updatedReminders
        
        #expect(response.id == reminderID)
        #expect(response.title == "Confirmar transfer")
        #expect(response.reminderDescription == "Motorista aguarda no portão 2")
        #expect(response.tripID == tripID)
        #expect(updatedReminders.count == 1)
        #expect(updatedReminders.first?.title == "Confirmar transfer")
    }
    
    @Test("It should throw emptyTitle when updated title is blank")
    func updateWithEmptyTitle() async {
        let (sut, reminderRepo) = makeSUT()
        let futureDate = Calendar.current.date(byAdding: .hour, value: 2, to: .now)!
        
        let request = UpdateReminderRequest(
            id: UUID(),
            date: futureDate,
            time: futureDate,
            title: "   ",
            reminderDescription: "Descrição",
            tripID: UUID()
        )
        
        await #expect(throws: ReminderError.emptyTitle) {
            try await sut.updateReminder(request: request)
        }
        
        let updatedReminders = await reminderRepo.updatedReminders
        #expect(updatedReminders.isEmpty)
    }
    
    @Test("It should throw dateNotAllowed when updated date is in a past minute")
    func updateWithPastDate() async {
        let (sut, reminderRepo) = makeSUT()
        let pastDate = Calendar.current.date(byAdding: .minute, value: -5, to: .now)!
        
        let request = UpdateReminderRequest(
            id: UUID(),
            date: pastDate,
            time: pastDate,
            title: "Título válido",
            reminderDescription: "Descrição",
            tripID: UUID()
        )
        
        await #expect(throws: ReminderError.dateNotAllowed) {
            try await sut.updateReminder(request: request)
        }
        
        let updatedReminders = await reminderRepo.updatedReminders
        #expect(updatedReminders.isEmpty)
    }
    
    @Test("It should propagate repository error when reminder does not exist")
    func updatePropagatesNotFound() async {
        let (sut, reminderRepo) = makeSUT()
        await reminderRepo.setError(ReminderError.notFound) // ajuste caso o nome do erro seja diferente
        
        let futureDate = Calendar.current.date(byAdding: .day, value: 1, to: .now)!
        let request = UpdateReminderRequest(
            id: UUID(),
            date: futureDate,
            time: futureDate,
            title: "Título válido",
            reminderDescription: "Descrição",
            tripID: UUID()
        )
        
        await #expect(throws: ReminderError.notFound) {
            try await sut.updateReminder(request: request)
        }
    }

    @MainActor
    @Test("It should reschedule notification when updating a reminder")
    func updateReschedulesNotification() async throws {
        let reminderRepo = ReminderUseCaseMocks()
        let scheduler = MockNotificationScheduler()
        let sut = UpdateReminderUseCase(
            reminderRepository: reminderRepo,
            notificationScheduler: scheduler
        )
        let futureDate = Calendar.current.date(byAdding: .hour, value: 3, to: .now)!
        let request = UpdateReminderRequest(
            id: UUID(),
            date: futureDate,
            time: futureDate,
            title: "Conferir documentos",
            reminderDescription: "RG e passagem",
            tripID: UUID()
        )

        _ = try await sut.updateReminder(request: request)
        let scheduled = await scheduler.scheduledRecords
        #expect(scheduled.count == 1)
        #expect(scheduled.first?.reminder.id == request.id)
        #expect(scheduled.first?.reminder.title == "Conferir documentos")
    }
}
