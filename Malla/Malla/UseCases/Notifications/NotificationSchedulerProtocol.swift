//
//  NotificationSchedulerProtocol.swift
//  Malla
//
//  Created by Malla on 08/12/26.
//

import Foundation

/// Domain/application output boundary for scheduling and cancelling local notifications.
///
/// Decouples use cases from `UserNotifications`, allowing infrastructure to schedule alerts via
/// `UNUserNotificationCenter` while unit tests inject deterministic doubles.
nonisolated protocol NotificationSchedulerProtocol: Sendable {

    /// Requests local notification authorization if the user has not yet been prompted.
    ///
    /// - Returns: `true` when the app is authorized to schedule local alerts; otherwise `false`.
    @discardableResult
    func requestAuthorizationIfNeeded() async -> Bool

    /// Schedules local notifications for all valid reminders belonging to a trip.
    ///
    /// Reminders with `.none` offset or a fire date in the past are skipped (and any stale pending
    /// requests with matching identifiers are cancelled).
    ///
    /// - Parameters:
    ///   - reminders: Reminders associated with the trip.
    ///   - tripDestination: Destination name used as body context when a reminder has no custom description.
    func scheduleNotifications(for reminders: [Reminder], tripDestination: String?) async

    /// Schedules or reschedules a single local notification for the given reminder.
    ///
    /// - Parameters:
    ///   - reminder: Reminder whose `date`, `time`, `title`, and `offset` define the alert.
    ///   - tripDestination: Associated trip destination name, if available.
    func scheduleNotification(for reminder: Reminder, tripDestination: String?) async

    /// Cancels pending local notifications matching the provided reminder identifiers.
    ///
    /// - Parameter reminderIDs: Identifiers of reminders whose notifications should be cancelled.
    func cancelNotifications(for reminderIDs: [UUID]) async

    /// Cancels all pending local notifications linked to the specified trip.
    ///
    /// - Parameter tripID: Unique identifier of the deleted or cleared trip.
    func cancelAllNotifications(for tripID: UUID) async
}
