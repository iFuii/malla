//
//  LocalNotificationService.swift
//  Malla
//
//  Created by Malla on 08/12/26.
//

import Foundation
@preconcurrency import UserNotifications

/// Minimal abstraction over `UNUserNotificationCenter` enabling deterministic unit tests
/// without depending on the system notification daemon.
nonisolated protocol UserNotificationCenterProtocol: Sendable {

    /// Returns the current notification authorization status.
    func authorizationStatus() async -> UNAuthorizationStatus

    /// Requests user authorization to display alerts, play sounds, and update the app badge.
    func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool

    /// Schedules or replaces a pending notification request.
    func add(_ request: UNNotificationRequest) async throws

    /// Cancels pending notification requests matching the given identifiers.
    func removePendingNotificationRequests(withIdentifiers identifiers: [String])

    /// Lists all currently pending notification requests.
    func pendingNotificationRequests() async -> [UNNotificationRequest]
}

nonisolated final class SystemUserNotificationCenter: UserNotificationCenterProtocol, @unchecked Sendable {

    private let center: UNUserNotificationCenter

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool {
        try await center.requestAuthorization(options: options)
    }

    func add(_ request: UNNotificationRequest) async throws {
        try await center.add(request)
    }

    func removePendingNotificationRequests(withIdentifiers identifiers: [String]) {
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    func pendingNotificationRequests() async -> [UNNotificationRequest] {
        await center.pendingNotificationRequests()
    }
}

/// Concrete `UserNotifications`-backed implementation of ``NotificationSchedulerProtocol``.
///
/// Maps each ``Reminder`` into a `UNNotificationRequest` with a deterministic identifier
/// (`"malla.reminder.<UUID>"`) and a `UNCalendarNotificationTrigger`, ensuring edits replace
/// existing alerts cleanly without duplicating them.
nonisolated final class LocalNotificationService: NotificationSchedulerProtocol, Sendable {

    /// Metadata keys stored inside `content.userInfo`.
    enum UserInfoKey {
        static let tripID = "tripID"
        static let reminderID = "reminderID"
    }

    private let center: any UserNotificationCenterProtocol
    private let calendar: Calendar
    private let nowProvider: @Sendable () -> Date

    /// Creates a local notification service instance.
    ///
    /// - Parameters:
    ///   - center: Notification center abstraction (defaults to `UNUserNotificationCenter.current()`).
    ///   - calendar: Calendar used to combine reminder date and time (defaults to `.current`).
    ///   - nowProvider: Current-date provider used when filtering past reminders.
    init(
        center: any UserNotificationCenterProtocol = SystemUserNotificationCenter(),
        calendar: Calendar = .current,
        nowProvider: @escaping @Sendable () -> Date = { .now }
    ) {
        self.center = center
        self.calendar = calendar
        self.nowProvider = nowProvider
    }

    /// Builds the deterministic notification identifier for a reminder.
    ///
    /// - Parameter reminderID: Unique identifier of the ``Reminder``.
    /// - Returns: Deterministic identifier formatted as `"malla.reminder.<UUID>"`.
    static func notificationIdentifier(for reminderID: UUID) -> String {
        "malla.reminder.\(reminderID.uuidString)"
    }

    /// Combines the calendar day of ``Reminder/date`` with the hour and minute of ``Reminder/time``
    /// into `DateComponents` suitable for `UNCalendarNotificationTrigger`.
    ///
    /// - Parameters:
    ///   - reminder: Source reminder.
    ///   - calendar: Calendar used to extract components.
    /// - Returns: `[.year, .month, .day, .hour, .minute]` components, or `nil` when `offset == .none`.
    static func fireDateComponents(
        for reminder: Reminder,
        calendar: Calendar = .current
    ) -> DateComponents? {
        guard reminder.offset != TripReminderOffset.none else {
            return nil
        }

        let dayComponents = calendar.dateComponents([.year, .month, .day], from: reminder.date)
        let timeComponents = calendar.dateComponents([.hour, .minute], from: reminder.time)

        var combined = DateComponents()
        combined.year = dayComponents.year
        combined.month = dayComponents.month
        combined.day = dayComponents.day
        combined.hour = timeComponents.hour
        combined.minute = timeComponents.minute
        return combined
    }

    /// Computes the exact fire date by combining ``Reminder/date`` and ``Reminder/time``.
    ///
    /// - Parameters:
    ///   - reminder: Reminder to evaluate.
    ///   - calendar: Calendar used to build the `Date`.
    /// - Returns: The resulting `Date`, or `nil` when `offset == .none` or components are invalid.
    static func fireDate(for reminder: Reminder, calendar: Calendar = .current) -> Date? {
        guard let components = fireDateComponents(for: reminder, calendar: calendar) else {
            return nil
        }
        return calendar.date(from: components)
    }

    // MARK: NotificationSchedulerProtocol

    @discardableResult
    func requestAuthorizationIfNeeded() async -> Bool {
        let status = await center.authorizationStatus()
        switch status {
        case .authorized, .provisional, .ephemeral:
            return true
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        case .denied:
            return false
        @unknown default:
            return false
        }
    }

    func scheduleNotifications(for reminders: [Reminder], tripDestination: String?) async {
        for reminder in reminders {
            await scheduleNotification(for: reminder, tripDestination: tripDestination)
        }
    }

    func scheduleNotification(for reminder: Reminder, tripDestination: String?) async {
        let identifier = Self.notificationIdentifier(for: reminder.id)

        guard let components = Self.fireDateComponents(for: reminder, calendar: calendar),
              let scheduledDate = calendar.date(from: components),
              scheduledDate > nowProvider() else {
            center.removePendingNotificationRequests(withIdentifiers: [identifier])
            return
        }

        let content = makeContent(for: reminder, tripDestination: tripDestination)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

        try? await center.add(request)
    }

    func cancelNotifications(for reminderIDs: [UUID]) async {
        guard !reminderIDs.isEmpty else { return }
        let identifiers = reminderIDs.map(Self.notificationIdentifier(for:))
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    func cancelAllNotifications(for tripID: UUID) async {
        let targetTripID = tripID.uuidString
        let pending = await center.pendingNotificationRequests()
        let matchingIdentifiers = pending.compactMap { request -> String? in
            guard let storedTripID = request.content.userInfo[UserInfoKey.tripID] as? String,
                  storedTripID == targetTripID else {
                return nil
            }
            return request.identifier
        }

        guard !matchingIdentifiers.isEmpty else { return }
        center.removePendingNotificationRequests(withIdentifiers: matchingIdentifiers)
    }

    // MARK: Conteúdo

    private func makeContent(
        for reminder: Reminder,
        tripDestination: String?
    ) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()

        let cleanTitle = reminder.title.trimmingCharacters(in: .whitespacesAndNewlines)
        content.title = cleanTitle.isEmpty ? "Lembrete de Viagem" : cleanTitle

        let cleanDescription = reminder.reminderDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanDestination = tripDestination?.trimmingCharacters(in: .whitespacesAndNewlines)

        if !cleanDescription.isEmpty {
            content.body = cleanDescription
        } else if let cleanDestination, !cleanDestination.isEmpty {
            content.body = "Prepare-se para sua viagem para \(cleanDestination)!"
        } else {
            content.body = "Você tem um lembrete de viagem programado."
        }

        content.sound = .default
        content.userInfo = [
            UserInfoKey.tripID: reminder.tripID.uuidString,
            UserInfoKey.reminderID: reminder.id.uuidString
        ]
        return content
    }
}
