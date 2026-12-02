//
//  DeleteReminderInputBoundary.swift
//  Malla
//
//  Created by Julio Sampaio on 02/12/26.
//

import Foundation


protocol DeleteReminderInputBoundary: Sendable {
    func deleteReminder(id: UUID) async throws
}
