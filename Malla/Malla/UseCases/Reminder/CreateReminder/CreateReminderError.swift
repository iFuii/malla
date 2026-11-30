//
//  CreateReminderError.swift
//  Malla
//
//  Created by Julio Sampaio on 30/11/26.
//

import Foundation

enum CreateReminderError: Error, Equatable, Sendable {
    case emptyTitle
    case tripNotFound
    case reminderAfterTripEnd
    case storageFailure
}
