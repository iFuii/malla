//
//  DeleteReminderUseCaseTests.swift
//  MallaTests
//

import Foundation
import Testing
@testable import Malla

/// Unit tests for ``DeleteReminderUseCase`` covering repository deletion and error propagation.
struct DeleteReminderUseCaseTests {
    
    private func makeSUT() -> (
        sut: DeleteReminderUseCase,
        reminderRepo: ReminderUseCaseMocks
    ) {
        let reminderRepo = ReminderUseCaseMocks()
        let sut = DeleteReminderUseCase(reminderRepository: reminderRepo)
        return (sut, reminderRepo)
    }
    
    @Test("It should call delete on repository with the given id")
    func deleteSuccess() async throws {
        let (sut, reminderRepo) = makeSUT()
        let targetID = UUID()
        
        try await sut.deleteReminder(id: targetID)
        
        let deletedIDs = await reminderRepo.deletedIDs
        #expect(deletedIDs == [targetID])
    }
    
    @Test("It should propagate repository error when deletion fails")
    func deletePropagatesError() async {
        let (sut, reminderRepo) = makeSUT()
        await reminderRepo
            .setError(
                ReminderError.notFound
            )
        
        await #expect(throws: ReminderError.notFound) {
            try await sut.deleteReminder(id: UUID())
        }
    }

    @MainActor
    @Test("It should cancel pending notification when deleting a reminder")
    func deleteCancelsNotification() async throws {
        let reminderRepo = ReminderUseCaseMocks()
        let scheduler = MockNotificationScheduler()
        let sut = DeleteReminderUseCase(
            reminderRepository: reminderRepo,
            notificationScheduler: scheduler
        )
        let targetID = UUID()

        try await sut.deleteReminder(id: targetID)
        let cancelledIDs = await scheduler.cancelledReminderIDs
        #expect(cancelledIDs == [targetID])
    }
}
