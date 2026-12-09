//
//  LocalNotificationServiceTests.swift
//  MallaTests
//
//  Created by Malla on 08/12/26.
//

import Foundation
import Testing
@preconcurrency import UserNotifications
@testable import Malla

/// Unit tests for ``LocalNotificationService`` using an in-memory notification center spy.
struct LocalNotificationServiceTests {

    // MARK: - Spy UNUserNotificationCenter

    private final class SyncUserNotificationCenter: UserNotificationCenterProtocol, @unchecked Sendable {
        private let lock = NSLock()
        var currentStatus: UNAuthorizationStatus = .notDetermined
        var requestAuthorizationResult = true
        var pendingRequests: [UNNotificationRequest] = []
        var requestAuthorizationCalls: [UNAuthorizationOptions] = []
        var removedIdentifiers: [[String]] = []

        func authorizationStatus() async -> UNAuthorizationStatus {
            lock.withLock { currentStatus }
        }

        func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool {
            lock.withLock {
                requestAuthorizationCalls.append(options)
                return requestAuthorizationResult
            }
        }

        func add(_ request: UNNotificationRequest) async throws {
            lock.withLock {
                pendingRequests.removeAll { $0.identifier == request.identifier }
                pendingRequests.append(request)
            }
        }

        func removePendingNotificationRequests(withIdentifiers identifiers: [String]) {
            lock.withLock {
                removedIdentifiers.append(identifiers)
                pendingRequests.removeAll { identifiers.contains($0.identifier) }
            }
        }

        func pendingNotificationRequests() async -> [UNNotificationRequest] {
            lock.withLock { pendingRequests }
        }
    }

    // MARK: - Helpers

    private func makeDate(year: Int, month: Int, day: Int, hour: Int, minute: Int) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        components.hour = hour
        components.minute = minute
        components.second = 0
        return Calendar.current.date(from: components)!
    }

    // MARK: - Authorization

    @Test("It should return true without requesting again when already authorized")
    func requestAuthorizationAlreadyAuthorized() async {
        let center = SyncUserNotificationCenter()
        center.currentStatus = .authorized
        let service = LocalNotificationService(center: center)

        let granted = await service.requestAuthorizationIfNeeded()

        #expect(granted == true)
        #expect(center.requestAuthorizationCalls.isEmpty)
    }

    @Test("It should return false without requesting again when previously denied")
    func requestAuthorizationDenied() async {
        let center = SyncUserNotificationCenter()
        center.currentStatus = .denied
        let service = LocalNotificationService(center: center)

        let granted = await service.requestAuthorizationIfNeeded()

        #expect(granted == false)
        #expect(center.requestAuthorizationCalls.isEmpty)
    }

    @Test("It should request alert, sound, and badge permissions when not determined")
    func requestAuthorizationWhenNotDetermined() async {
        let center = SyncUserNotificationCenter()
        center.currentStatus = .notDetermined
        center.requestAuthorizationResult = true
        let service = LocalNotificationService(center: center)

        let granted = await service.requestAuthorizationIfNeeded()

        #expect(granted == true)
        #expect(center.requestAuthorizationCalls == [[.alert, .sound, .badge]])
    }

    // MARK: - Scheduling

    @Test("It should schedule notification with exact combined date/time, custom title, destination body, and metadata")
    func scheduleExactDateAndCustomPayload() async throws {
        let now = makeDate(year: 2026, month: 12, day: 10, hour: 10, minute: 0)
        let center = SyncUserNotificationCenter()
        let service = LocalNotificationService(center: center, nowProvider: { now })

        let reminderDate = makeDate(year: 2026, month: 12, day: 20, hour: 0, minute: 0)
        let reminderTime = makeDate(year: 2000, month: 1, day: 1, hour: 14, minute: 45)
        let tripID = UUID()
        let reminder = Reminder(
            id: UUID(),
            date: reminderDate,
            time: reminderTime,
            title: "  Fazer check-in no voo  ",
            reminderDescription: "",
            tripID: tripID,
            offset: .oneDay
        )

        await service.scheduleNotification(for: reminder, tripDestination: "Florianópolis")

        #expect(center.pendingRequests.count == 1)
        let request = try #require(center.pendingRequests.first)
        #expect(request.identifier == "malla.reminder.\(reminder.id.uuidString)")
        #expect(request.content.title == "Fazer check-in no voo")
        #expect(request.content.body == "Prepare-se para sua viagem para Florianópolis!")
        #expect(request.content.sound == .default)
        #expect(request.content.userInfo["tripID"] as? String == tripID.uuidString)
        #expect(request.content.userInfo["reminderID"] as? String == reminder.id.uuidString)

        let trigger = try #require(request.trigger as? UNCalendarNotificationTrigger)
        #expect(trigger.repeats == false)
        #expect(trigger.dateComponents.year == 2026)
        #expect(trigger.dateComponents.month == 12)
        #expect(trigger.dateComponents.day == 20)
        #expect(trigger.dateComponents.hour == 14)
        #expect(trigger.dateComponents.minute == 45)
    }

    @Test("It should use fallback title and reminder description when available")
    func scheduleUsesDescriptionAndFallbackTitle() async throws {
        let now = makeDate(year: 2026, month: 12, day: 10, hour: 10, minute: 0)
        let center = SyncUserNotificationCenter()
        let service = LocalNotificationService(center: center, nowProvider: { now })

        let future = makeDate(year: 2026, month: 12, day: 15, hour: 8, minute: 30)
        let reminder = Reminder(
            id: UUID(),
            date: future,
            time: future,
            title: "   ",
            reminderDescription: "Separar documentos e cartão de embarque",
            tripID: UUID(),
            offset: nil
        )

        await service.scheduleNotification(for: reminder, tripDestination: "Recife")

        let request = try #require(center.pendingRequests.first)
        #expect(request.content.title == "Lembrete de Viagem")
        #expect(request.content.body == "Separar documentos e cartão de embarque")
    }

    @Test("It should ignore and cancel reminders with offset none or past fire date")
    func ignoreNoneOffsetAndPastDate() async {
        let now = makeDate(year: 2026, month: 12, day: 10, hour: 10, minute: 0)
        let center = SyncUserNotificationCenter()
        let service = LocalNotificationService(center: center, nowProvider: { now })

        let future = makeDate(year: 2026, month: 12, day: 15, hour: 9, minute: 0)
        let past = makeDate(year: 2026, month: 12, day: 10, hour: 9, minute: 59)

        let noneReminder = Reminder(
            id: UUID(),
            date: future,
            time: future,
            title: "Sem alerta",
            reminderDescription: "",
            tripID: UUID(),
            offset: TripReminderOffset.none
        )
        let pastReminder = Reminder(
            id: UUID(),
            date: past,
            time: past,
            title: "Atrasado",
            reminderDescription: "",
            tripID: UUID(),
            offset: .oneHour
        )

        await service.scheduleNotifications(for: [noneReminder, pastReminder], tripDestination: "Natal")

        #expect(center.pendingRequests.isEmpty)
        #expect(center.removedIdentifiers.flatMap { $0 } == [
            "malla.reminder.\(noneReminder.id.uuidString)",
            "malla.reminder.\(pastReminder.id.uuidString)"
        ])
    }

    @Test("It should cancel only notifications matching the given tripID")
    func cancelAllNotificationsForTrip() async throws {
        let now = makeDate(year: 2026, month: 12, day: 10, hour: 10, minute: 0)
        let center = SyncUserNotificationCenter()
        let service = LocalNotificationService(center: center, nowProvider: { now })

        let targetTripID = UUID()
        let otherTripID = UUID()
        let future = makeDate(year: 2026, month: 12, day: 20, hour: 9, minute: 0)

        let first = Reminder(id: UUID(), date: future, time: future, title: "Passaporte", reminderDescription: "", tripID: targetTripID, offset: .oneDay)
        let second = Reminder(id: UUID(), date: future, time: future, title: "Remédios", reminderDescription: "", tripID: targetTripID, offset: .twoHours)
        let other = Reminder(id: UUID(), date: future, time: future, title: "Outro", reminderDescription: "", tripID: otherTripID, offset: .oneDay)

        await service.scheduleNotifications(for: [first, second, other], tripDestination: "Salvador")
        #expect(center.pendingRequests.count == 3)

        await service.cancelAllNotifications(for: targetTripID)

        #expect(center.pendingRequests.count == 1)
        #expect(center.pendingRequests.first?.identifier == "malla.reminder.\(other.id.uuidString)")
    }

    @Test("It should replace pending notification request when rescheduling with the same reminder id")
    func reschedulingReplacesExistingRequest() async throws {
        let now = makeDate(year: 2026, month: 12, day: 10, hour: 10, minute: 0)
        let center = SyncUserNotificationCenter()
        let service = LocalNotificationService(center: center, nowProvider: { now })

        let reminderID = UUID()
        let tripID = UUID()
        let initialDate = makeDate(year: 2026, month: 12, day: 20, hour: 9, minute: 0)
        let updatedDate = makeDate(year: 2026, month: 12, day: 22, hour: 7, minute: 0)

        let initial = Reminder(id: reminderID, date: initialDate, time: initialDate, title: "Título inicial", reminderDescription: "", tripID: tripID, offset: .oneDay)
        let updated = Reminder(id: reminderID, date: updatedDate, time: updatedDate, title: "Título atualizado", reminderDescription: "", tripID: tripID, offset: .twoHours)

        await service.scheduleNotification(for: initial, tripDestination: "Curitiba")
        await service.scheduleNotification(for: updated, tripDestination: "Curitiba")

        #expect(center.pendingRequests.count == 1)
        let request = try #require(center.pendingRequests.first)
        #expect(request.content.title == "Título atualizado")
        let trigger = try #require(request.trigger as? UNCalendarNotificationTrigger)
        #expect(trigger.dateComponents.day == 22)
        #expect(trigger.dateComponents.hour == 7)
    }

    @Test("It should cancel pending notifications by deterministic reminder identifier")
    func cancelNotificationsByReminderIDs() async {
        let now = makeDate(year: 2026, month: 12, day: 10, hour: 10, minute: 0)
        let center = SyncUserNotificationCenter()
        let service = LocalNotificationService(center: center, nowProvider: { now })

        let future = makeDate(year: 2026, month: 12, day: 20, hour: 9, minute: 0)
        let first = Reminder(id: UUID(), date: future, time: future, title: "Primeiro", reminderDescription: "", tripID: UUID(), offset: .oneDay)
        let second = Reminder(id: UUID(), date: future, time: future, title: "Segundo", reminderDescription: "", tripID: UUID(), offset: .oneHour)

        await service.scheduleNotifications(for: [first, second], tripDestination: "Belém")
        await service.cancelNotifications(for: [first.id])

        #expect(center.pendingRequests.map(\.identifier) == ["malla.reminder.\(second.id.uuidString)"])
    }
}
