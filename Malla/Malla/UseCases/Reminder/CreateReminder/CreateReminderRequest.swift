//
//  CreateReminderRequest.swift
//  Malla
//
//  Created by Julio Sampaio on 29/11/26.
//

import Foundation

struct CreateReminderRequest: Sendable {
    var id: UUID = UUID()
    var date: Date
    var time: Date
    var title: String
    var reminderDescription: String?
    var tripID: UUID
}
