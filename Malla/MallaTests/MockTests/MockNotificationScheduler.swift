//
//  MockNotificationScheduler.swift
//  MallaTests
//
//  Created by Malla on 08/12/26.
//

import Foundation
@testable import Malla

/// Actor-isolated ``NotificationSchedulerProtocol`` mock recording scheduled and cancelled notifications.
actor MockNotificationScheduler: NotificationSchedulerProtocol {

    /// Captured notification scheduling invocation for assertion in tests.
    struct ScheduledRecord: Equatable, Sendable {
        let reminder: Reminder
        let tripDestination: String?
    }

    private var authorizationGranted = true
    private(set) var requestAuthorizationCallCount = 0
    private(set) var scheduledRecords: [ScheduledRecord] = []
    private(set) var cancelledReminderIDs: [UUID] = []
    private(set) var cancelledTripIDs: [UUID] = []

    func setAuthorizationGranted(_ granted: Bool) {
        authorizationGranted = granted
    }

    func requestAuthorizationIfNeeded() async -> Bool {
        requestAuthorizationCallCount += 1
        return authorizationGranted
    }

    func scheduleNotifications(for reminders: [Reminder], tripDestination: String?) async {
        for reminder in reminders {
            await scheduleNotification(for: reminder, tripDestination: tripDestination)
        }
    }

    func scheduleNotification(for reminder: Reminder, tripDestination: String?) async {
        guard reminder.offset != TripReminderOffset.none else { return }
        scheduledRecords.append(ScheduledRecord(reminder: reminder, tripDestination: tripDestination))
    }

    func cancelNotifications(for reminderIDs: [UUID]) async {
        cancelledReminderIDs.append(contentsOf: reminderIDs)
    }

    func cancelAllNotifications(for tripID: UUID) async {
        cancelledTripIDs.append(tripID)
    }
}
