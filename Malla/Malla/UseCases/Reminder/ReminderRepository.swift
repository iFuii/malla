//
//  ReminderRepository.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 27/11/26.
//

import Foundation

/// Domain persistence interface for ``Reminder`` entities.
protocol ReminderRepository: Sendable {
    /// Persists a new reminder.
    func create(reminder: Reminder) async throws -> Reminder
    /// Deletes the reminder matching `id`.
    func delete(id: UUID) async throws
    /// Updates an existing reminder and returns the persisted entity.
    func update(reminder: Reminder) async throws -> Reminder
}
