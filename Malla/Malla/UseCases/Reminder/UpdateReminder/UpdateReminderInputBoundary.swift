//
//  UpdateReminderInputBoundary.swift
//  Malla
//
//  Created by Julio Sampaio on 02/12/26.
//

import Foundation

protocol UpdateReminderInputBoundary: Sendable {
    func updateReminder(request: UpdateReminderRequest) async throws -> ReminderResponse
}
