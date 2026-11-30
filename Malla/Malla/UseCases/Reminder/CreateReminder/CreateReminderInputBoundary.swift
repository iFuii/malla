//
//  CreateReminderInputBoundary.swift
//  Malla
//
//  Created by Julio Sampaio on 30/11/26.
//

import Foundation

protocol CreateReminderInputBoundary: Sendable {
    func createReminder(reminder: CreateReminderRequest) async throws -> CreateReminderResponse
    
    
}
