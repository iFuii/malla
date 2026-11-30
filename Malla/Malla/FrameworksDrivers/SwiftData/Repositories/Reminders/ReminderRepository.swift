//
//  ReminderRepository.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 27/11/26.
//

import Foundation

protocol ReminderRepository: Sendable {
    func create(_ reminder: Reminder) async throws
    func delete(id: UUID) async throws
    func update(_ reminder: Reminder) async throws
    func deleteAll(tripID: UUID) async throws
}
