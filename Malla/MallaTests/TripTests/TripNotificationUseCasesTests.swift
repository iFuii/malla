//
//  TripNotificationUseCasesTests.swift
//  MallaTests
//
//  Created by Malla on 08/12/26.
//

import Foundation
import Testing
@testable import Malla

/// Unit tests verifying notification scheduling and cancellation across trip and reminder use cases.
@MainActor
struct TripNotificationUseCasesTests {

    private func makeTrip(
        id: UUID = UUID(),
        destination: String = "Fortaleza",
        date: Date = Calendar.current.date(byAdding: .day, value: 5, to: .now)!,
        reminders: [Reminder] = []
    ) -> Trip {
        Trip(
            id: id,
            name: destination,
            date: date,
            ufPicture: .ce,
            type: .freeTime,
            duration: 4,
            ufOrigin: .sp,
            ufDestination: .ce,
            origin: "São Paulo",
            destination: destination,
            reminders: reminders
        )
    }

    private func makeReminder(
        id: UUID = UUID(),
        tripID: UUID,
        title: String = "Fazer check-in",
        daysFromNow: Int = 4,
        offset: TripReminderOffset? = .oneDay
    ) -> Reminder {
        let fireDate = Calendar.current.date(byAdding: .day, value: daysFromNow, to: .now)!
        return Reminder(
            id: id,
            date: fireDate,
            time: fireDate,
            title: title,
            reminderDescription: "",
            tripID: tripID,
            offset: offset
        )
    }

    @Test("Paused reminders never request permission, and re-enabling schedules the same reminders")
    func pauseAndResumeNotifications() async throws {
        let repository = MockTripRepository()
        let scheduler = MockNotificationScheduler()
        let create = CreateTripUseCase(
            reminderRepository: ReminderUseCaseMocks(), tripRepository: repository, notificationScheduler: scheduler
        )
        let update = UpdateTripUseCase(repository: repository, notificationScheduler: scheduler)
        let id = UUID()
        let reminder = makeReminder(tripID: id)
        var trip = makeTrip(id: id, reminders: [reminder])
        trip.remindersEnabled = false
        try await create.createTrip(trip)
        #expect(await scheduler.requestAuthorizationCallCount == 0)
        #expect(await scheduler.scheduledRecords.isEmpty)

        trip.remindersEnabled = true
        try await update.updateTrip(trip)
        #expect(await scheduler.scheduledRecords.map(\.reminder) == [reminder])

        repository.setTrips([trip])
        trip.remindersEnabled = false
        try await update.updateTrip(trip)
        #expect(await scheduler.cancelledReminderIDs == [reminder.id])
        #expect(await scheduler.requestAuthorizationCallCount == 1)
    }

    @Test("CreateTripUseCase should request permission and schedule active reminders")
    func createTripSchedulesActiveReminders() async throws {
        let tripRepo = MockTripRepository()
        let reminderRepo = ReminderUseCaseMocks()
        let scheduler = MockNotificationScheduler()
        let sut = CreateTripUseCase(
            reminderRepository: reminderRepo,
            tripRepository: tripRepo,
            notificationScheduler: scheduler
        )

        let tripID = UUID()
        let active = makeReminder(tripID: tripID, title: "Levar passaporte", offset: .oneDay)
        let disabled = makeReminder(tripID: tripID, title: "Ignorado", offset: TripReminderOffset.none)
        let trip = makeTrip(id: tripID, destination: "Porto Alegre", reminders: [active, disabled])

        try await sut.createTrip(trip)

        let savedTrips = tripRepo.trips
        let authCalls = await scheduler.requestAuthorizationCallCount
        let scheduled = await scheduler.scheduledRecords

        #expect(savedTrips.count == 1)
        #expect(authCalls == 1)
        #expect(scheduled.count == 1)
        #expect(scheduled.first?.reminder.id == active.id)
        #expect(scheduled.first?.reminder.title == "Levar passaporte")
        #expect(scheduled.first?.tripDestination == "Porto Alegre")
    }

    @Test("CreateTripUseCase should still save trip when notification permission is denied")
    func createTripSavesEvenIfPermissionDenied() async throws {
        let tripRepo = MockTripRepository()
        let reminderRepo = ReminderUseCaseMocks()
        let scheduler = MockNotificationScheduler()
        await scheduler.setAuthorizationGranted(false)
        let sut = CreateTripUseCase(
            reminderRepository: reminderRepo,
            tripRepository: tripRepo,
            notificationScheduler: scheduler
        )

        let tripID = UUID()
        let reminder = makeReminder(tripID: tripID, title: "Confirmar hotel")
        let trip = makeTrip(id: tripID, reminders: [reminder])

        try await sut.createTrip(trip)

        let savedTrips = tripRepo.trips
        let scheduled = await scheduler.scheduledRecords
        #expect(savedTrips.count == 1)
        #expect(scheduled.isEmpty)
    }

    @Test("UpdateTripUseCase should cancel removed/none reminders and reschedule updated ones")
    func updateTripCancelsRemovedAndReschedulesUpdated() async throws {
        let tripRepo = MockTripRepository()
        let scheduler = MockNotificationScheduler()
        let sut = UpdateTripUseCase(repository: tripRepo, notificationScheduler: scheduler)

        let tripID = UUID()
        let keptID = UUID()
        let removedID = UUID()
        let oldKept = makeReminder(id: keptID, tripID: tripID, title: "Título antigo", offset: .oneDay)
        let removed = makeReminder(id: removedID, tripID: tripID, title: "Será removido", offset: .twoDays)
        let originalTrip = makeTrip(id: tripID, destination: "Recife", reminders: [oldKept, removed])
        tripRepo.setTrips([originalTrip])

        let updatedKept = makeReminder(id: keptID, tripID: tripID, title: "Título novo", daysFromNow: 6, offset: .twoDays)
        let newlyAdded = makeReminder(tripID: tripID, title: "Novo lembrete", daysFromNow: 7, offset: .oneWeek)
        let updatedTrip = makeTrip(id: tripID, destination: "Recife", reminders: [updatedKept, newlyAdded])

        _ = try await sut.updateTrip(updatedTrip)

        let cancelledIDs = await scheduler.cancelledReminderIDs
        let scheduled = await scheduler.scheduledRecords

        #expect(cancelledIDs == [removedID])
        #expect(scheduled.map(\.reminder.id) == [keptID, newlyAdded.id])
        #expect(scheduled.first?.reminder.title == "Título novo")
    }

    @Test("DeleteTripUseCase should cancel reminder and trip notifications")
    func deleteTripCancelsAllNotifications() async throws {
        let tripRepo = MockTripRepository()
        let scheduler = MockNotificationScheduler()
        let sut = DeleteTripUseCase(repository: tripRepo, notificationScheduler: scheduler)

        let tripID = UUID()
        let reminder = makeReminder(tripID: tripID, title: "Carregar câmera")
        let trip = makeTrip(id: tripID, reminders: [reminder])
        tripRepo.setTrips([trip])

        try await sut.deleteTrip(tripID: tripID)

        let remainingTrips = tripRepo.trips
        let cancelledReminderIDs = await scheduler.cancelledReminderIDs
        let cancelledTripIDs = await scheduler.cancelledTripIDs

        #expect(remainingTrips.isEmpty)
        #expect(cancelledReminderIDs == [reminder.id])
        #expect(cancelledTripIDs == [tripID])
    }
}
