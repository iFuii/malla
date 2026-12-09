//
//  UpdateReminderResponse.swift
//  Malla
//
//  Created by Julio Sampaio on 29/11/26.
//

import Foundation

nonisolated struct UpdateReminderResponse: Codable, Equatable, Sendable {
    var id: UUID
    var date: Date
    var time: Date
    var title: String
    var reminderDescription: String
}
