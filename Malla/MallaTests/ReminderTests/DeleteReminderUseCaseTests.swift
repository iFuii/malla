//
//  DeleteReminderUseCaseTests.swift
//  MallaTests
//

import Foundation
import Testing
@testable import Malla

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
}
