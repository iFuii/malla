//
//  DeleteReminderUseCase.swift
//  Malla
//
//  Created by Julio Sampaio on 02/12/26.
//

import Foundation

final class DeleteReminderUseCase: DeleteReminderInputBoundary, Sendable {
    private let reminderRepository: ReminderRepository
    
    init(reminderRepository: ReminderRepository) {
        self.reminderRepository = reminderRepository
    }
    
    func deleteReminder(id: UUID) async throws {
        try await reminderRepository.delete(id: id)
        
    }

    
}
