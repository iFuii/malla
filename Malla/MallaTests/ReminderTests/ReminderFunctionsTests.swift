//
//  ReminderFunctionsTests.swift
//  MallaTests
//
//  Created by Malla on 08/12/26.
//

import Foundation
import SwiftData
import Testing
@testable import Malla

/// Unit tests covering reminder persistence, mapping, offset calculation, use case edge cases,
/// and ``PlanTripViewModel`` reminder operations not already covered by existing suites (#134).
@Suite("Reminder Functions Tests")
@MainActor
struct ReminderFunctionsTests {

    /// Shared in-memory SwiftData fixture helper for trip and reminder repository tests.
    private let tripMock = TripMock()

    /// Builds a sample ``Trip`` domain entity with sensible defaults for reminder tests.
    ///
    /// - Parameters:
    ///   - id: Unique identifier for the trip.
    ///   - destination: Destination city name.
    /// - Returns: A configured ``Trip`` instance scheduled ten days in the future.
    private func makeTrip(
        id: UUID = UUID(),
        destination: String = "Florianópolis"
    ) -> Trip {
        Trip(
            id: id,
            name: destination,
            date: Calendar.current.date(byAdding: .day, value: 10, to: .now)!,
            ufPicture: .sc,
            type: .freeTime,
            duration: 4,
            ufOrigin: .sp,
            ufDestination: .sc,
            origin: "São Paulo",
            destination: destination
        )
    }

    /// Creates a ``PlanTripViewModel`` backed by deterministic spy use cases.
    ///
    /// - Parameter luggage: Available luggage items exposed to the form.
    /// - Returns: An isolated ``PlanTripViewModel`` ready for reminder state assertions.
    private func makePlanTripViewModel(luggage: [Luggage] = []) -> PlanTripViewModel {
        PlanTripViewModel(
            tripID: nil,
            getTrips: SpyGetTripUseCase(),
            createTrip: SpyCreateTripUseCase(),
            updateTrip: SpyUpdateTripUseCase(),
            getLuggage: SpyGetLuggageUseCase(luggage: luggage),
            getCities: SpyGetCitiesUseCase()
        )
    }

    // MARK: - SwiftDataReminderRepository

    /// Verifies that ``SwiftDataReminderRepository/update(reminder:)`` mutates an existing
    /// persisted ``ReminderModel`` including its `title`, `reminderDescription`, `date`, `time`,
    /// and `offsetRawValue`.
    ///
    /// - Precondition: A reminder with `.oneDay` offset is persisted in an in-memory container.
    /// - Expected result: Calling `update(reminder:)` updates both the returned entity and the
    ///   stored SwiftData model fields.
    @Test("SwiftDataReminderRepository should update persisted fields and offset on an existing reminder")
    func repositoryUpdatesPersistedReminderFieldsAndOffset() async throws {
        let (repository, container) = try tripMock.makeSUT()
        let tripID = try tripMock.seedTrip(in: container)

        let initialDate = Calendar.current.date(byAdding: .day, value: 3, to: .now)!
        let original = Reminder(
            id: UUID(),
            date: initialDate,
            time: initialDate,
            title: "Check-in inicial",
            reminderDescription: "Descrição inicial",
            tripID: tripID,
            offset: .oneDay
        )
        _ = try await repository.create(reminder: original)

        let updatedDate = Calendar.current.date(byAdding: .day, value: 5, to: .now)!
        let edited = Reminder(
            id: original.id,
            date: updatedDate,
            time: updatedDate,
            title: "Check-in atualizado",
            reminderDescription: "Portão 4",
            tripID: tripID,
            offset: .twoDays
        )

        let returned = try await repository.update(reminder: edited)

        let context = container.mainContext
        let targetID = original.id
        let descriptor = FetchDescriptor<ReminderModel>(predicate: #Predicate { $0.id == targetID })
        let stored = try #require(try context.fetch(descriptor).first)

        #expect(returned.id == original.id)
        #expect(returned.title == "Check-in atualizado")
        #expect(returned.reminderDescription == "Portão 4")
        #expect(returned.offset == .twoDays)

        #expect(stored.title == "Check-in atualizado")
        #expect(stored.reminderDescription == "Portão 4")
        #expect(stored.date == updatedDate)
        #expect(stored.time == updatedDate)
        #expect(stored.offsetRawValue == TripReminderOffset.twoDays.rawValue)
    }

    /// Verifies that ``SwiftDataReminderRepository/update(reminder:)`` throws
    /// ``ReminderError/reminderNotFound`` when no reminder exists for the provided identifier.
    ///
    /// - Precondition: An empty in-memory SwiftData container.
    /// - Expected result: `update(reminder:)` throws `ReminderError.reminderNotFound`.
    @Test("SwiftDataReminderRepository should throw reminderNotFound when updating an unknown id")
    func repositoryUpdateThrowsNotFoundForMissingID() async throws {
        let (repository, _) = try tripMock.makeSUT()
        let missing = tripMock.makeReminder(tripID: UUID())

        await #expect(throws: ReminderError.reminderNotFound) {
            _ = try await repository.update(reminder: missing)
        }
    }

    /// Verifies that ``SwiftDataReminderRepository/delete(id:)`` throws
    /// ``ReminderError/reminderNotFound`` when the target identifier does not exist.
    ///
    /// - Precondition: An empty in-memory SwiftData container.
    /// - Expected result: `delete(id:)` throws `ReminderError.reminderNotFound`.
    @Test("SwiftDataReminderRepository should throw reminderNotFound when deleting an unknown id")
    func repositoryDeleteThrowsNotFoundForMissingID() async throws {
        let (repository, _) = try tripMock.makeSUT()

        await #expect(throws: ReminderError.reminderNotFound) {
            try await repository.delete(id: UUID())
        }
    }

    // MARK: - TripReminderOffset & ReminderMapper

    /// Verifies that every ``TripReminderOffset`` case returns its exact advance notice in minutes.
    ///
    /// - Precondition: All cases of ``TripReminderOffset/allCases``.
    /// - Expected result: `.none` returns `nil`, and each remaining case maps to its exact minute count.
    @Test("TripReminderOffset should map all cases to exact advance minutes")
    func tripReminderOffsetMinutesMappingCoversAllCases() {
        let expected: [(TripReminderOffset, Int?)] = [
            (.none, nil),
            (.oneDay, 1_440),
            (.twoDays, 2_880),
            (.oneWeek, 10_080),
            (.twoWeeks, 20_160),
            (.oneMonth, 777_600),
            (.twoMonths, 1_555_200),
            (.threeMonths, 3_110_400),
            (.sixMonths, 6_220_800)
        ]

        #expect(TripReminderOffset.allCases.count == expected.count)
        for (offset, minutes) in expected {
            #expect(offset.minutes == minutes)
        }
    }

    /// Verifies that ``ReminderMapper/toEntity(_:)`` defaults `nil` description to an empty
    /// string and unknown `offsetRawValue` strings to `nil`, and that ``ReminderMapper/apply(_:to:)``
    /// updates all mutable fields on an existing ``ReminderModel``.
    ///
    /// - Precondition: A ``ReminderModel`` attached to a ``TripModel`` with `nil` description and
    ///   an unrecognized `offsetRawValue`.
    /// - Expected result: `toEntity(_:)` produces `""` and `offset == nil`; `apply(_:to:)` updates
    ///   all fields in place.
    @Test("ReminderMapper should handle nil description, unknown offset fallback, and in-place apply")
    func reminderMapperHandlesNilDescriptionAndAppliesUpdates() {
        let tripModel = TripModel(
            id: UUID(),
            name: "Curitiba",
            date: .now,
            UFPicture: .pr,
            type: .work,
            duration: 2,
            ufOrigin: .sp,
            ufDestination: .pr,
            origin: "São Paulo",
            destination: "Curitiba"
        )
        let model = ReminderModel(
            id: UUID(),
            date: .now,
            time: .now,
            title: "Original",
            reminderDescription: nil,
            trip: tripModel,
            offsetRawValue: "unknown_offset"
        )

        let mapped = ReminderMapper.toEntity(model)
        #expect(mapped.reminderDescription.isEmpty)
        #expect(mapped.offset == nil)
        #expect(mapped.tripID == tripModel.id)

        let updatedDate = Date(timeIntervalSince1970: 1_900_000_000)
        let updatedEntity = Reminder(
            id: model.id,
            date: updatedDate,
            time: updatedDate,
            title: "Atualizado",
            reminderDescription: "Nova descrição",
            tripID: tripModel.id,
            offset: .oneWeek
        )
        ReminderMapper.apply(updatedEntity, to: model)

        #expect(model.title == "Atualizado")
        #expect(model.reminderDescription == "Nova descrição")
        #expect(model.date == updatedDate)
        #expect(model.time == updatedDate)
        #expect(model.offsetRawValue == TripReminderOffset.oneWeek.rawValue)
    }

    // MARK: - Reminder Use Cases Edge Cases

    /// Verifies that ``CreateReminderUseCase`` trims whitespace from `title`, persists the
    /// reminder even when notification permission is denied, and skips scheduling.
    ///
    /// - Precondition: `MockNotificationScheduler` denies authorization; `CreateReminderRequest`
    ///   contains leading/trailing whitespace in `title`.
    /// - Expected result: Reminder is saved with trimmed title and no notification is scheduled.
    @Test("CreateReminderUseCase should trim title and still persist when notification permission is denied")
    func createReminderTrimsTitleAndPersistsWhenNotificationDenied() async throws {
        let reminderRepo = ReminderUseCaseMocks()
        let tripRepo = MockTripRepository()
        let scheduler = MockNotificationScheduler()
        await scheduler.setAuthorizationGranted(false)

        let trip = makeTrip()
        tripRepo.setTrips([trip])
        let sut = CreateReminderUseCase(
            reminderRepository: reminderRepo,
            tripRepository: tripRepo,
            notificationScheduler: scheduler
        )

        let future = Calendar.current.date(byAdding: .day, value: 2, to: .now)!
        let request = CreateReminderRequest(
            id: UUID(),
            date: future,
            time: future,
            title: "   Levar carregador   ",
            reminderDescription: nil,
            tripID: trip.id
        )

        let response = try await sut.createReminder(reminder: request)
        let scheduled = await scheduler.scheduledRecords
        let authCount = await scheduler.requestAuthorizationCallCount

        #expect(response.title == "Levar carregador")
        #expect(reminderRepo.createdReminders.count == 1)
        #expect(authCount == 1)
        #expect(scheduled.isEmpty)
    }

    /// Verifies that ``CreateReminderUseCase`` rejects a reminder whose calendar day is today
    /// when its combined wall-clock time (`00:00`) is already in the past.
    ///
    /// - Precondition: `date` is set to today and `time` is `00:00` (start of today).
    /// - Expected result: `createReminder(reminder:)` throws ``ReminderError/dateNotAllowed`` and
    ///   persists nothing.
    @Test("CreateReminderUseCase should reject today date paired with a past wall-clock time")
    func createReminderRejectsCombinedTodayDateWithPastTime() async {
        let reminderRepo = ReminderUseCaseMocks()
        let tripRepo = MockTripRepository()
        let trip = makeTrip()
        tripRepo.setTrips([trip])
        let sut = CreateReminderUseCase(reminderRepository: reminderRepo, tripRepository: tripRepo)

        let todayStart = Calendar.current.startOfDay(for: .now)
        let request = CreateReminderRequest(
            id: UUID(),
            date: todayStart,
            time: todayStart,
            title: "Check-in atrasado",
            reminderDescription: nil,
            tripID: trip.id
        )

        await #expect(throws: ReminderError.dateNotAllowed) {
            _ = try await sut.createReminder(reminder: request)
        }
        #expect(reminderRepo.createdReminders.isEmpty)
    }

    /// Verifies that ``UpdateReminderUseCase`` resolves the owning trip's destination via
    /// ``TripRepository`` and forwards it to the notification scheduler.
    ///
    /// - Precondition: `MockTripRepository` contains the owning trip; notification permission is granted.
    /// - Expected result: `scheduleNotification(for:tripDestination:)` receives the trip's destination.
    @Test("UpdateReminderUseCase should forward resolved trip destination when rescheduling")
    func updateReminderForwardsTripDestinationToNotificationScheduler() async throws {
        let reminderRepo = ReminderUseCaseMocks()
        let tripRepo = MockTripRepository()
        let scheduler = MockNotificationScheduler()

        let trip = makeTrip(destination: "Gramado")
        tripRepo.setTrips([trip])
        let sut = UpdateReminderUseCase(
            reminderRepository: reminderRepo,
            tripRepository: tripRepo,
            notificationScheduler: scheduler
        )

        let future = Calendar.current.date(byAdding: .day, value: 3, to: .now)!
        let request = UpdateReminderRequest(
            id: UUID(),
            date: future,
            time: future,
            title: "Reservar passeio",
            reminderDescription: "Vale dos Vinhedos",
            tripID: trip.id
        )

        _ = try await sut.updateReminder(request: request)
        let scheduled = await scheduler.scheduledRecords

        #expect(scheduled.count == 1)
        #expect(scheduled.first?.tripDestination == "Gramado")
        #expect(scheduled.first?.reminder.title == "Reservar passeio")
    }

    /// Verifies that ``UpdateReminderUseCase`` still saves the updated reminder when notification
    /// authorization is denied, without scheduling an alert.
    ///
    /// - Precondition: `MockNotificationScheduler` denies authorization.
    /// - Expected result: Repository receives the updated reminder and `scheduledRecords` stays empty.
    @Test("UpdateReminderUseCase should still update repository when notification permission is denied")
    func updateReminderPersistsWhenNotificationDenied() async throws {
        let reminderRepo = ReminderUseCaseMocks()
        let scheduler = MockNotificationScheduler()
        await scheduler.setAuthorizationGranted(false)

        let sut = UpdateReminderUseCase(
            reminderRepository: reminderRepo,
            notificationScheduler: scheduler
        )

        let future = Calendar.current.date(byAdding: .hour, value: 4, to: .now)!
        let request = UpdateReminderRequest(
            id: UUID(),
            date: future,
            time: future,
            title: "Confirmar reserva",
            reminderDescription: "Hotel",
            tripID: UUID()
        )

        let response = try await sut.updateReminder(request: request)
        let scheduled = await scheduler.scheduledRecords

        #expect(response.title == "Confirmar reserva")
        #expect(reminderRepo.updatedReminders.count == 1)
        #expect(scheduled.isEmpty)
    }

    /// Verifies that ``DeleteReminderUseCase`` does not cancel notifications if repository
    /// deletion fails.
    ///
    /// - Precondition: `ReminderUseCaseMocks` is configured to throw `ReminderError.reminderNotFound`.
    /// - Expected result: `deleteReminder(id:)` throws and `cancelledReminderIDs` remains empty.
    @Test("DeleteReminderUseCase should not cancel notification when repository deletion throws")
    func deleteReminderDoesNotCancelNotificationOnRepositoryError() async {
        let reminderRepo = ReminderUseCaseMocks()
        reminderRepo.setError(ReminderError.reminderNotFound)
        let scheduler = MockNotificationScheduler()
        let sut = DeleteReminderUseCase(
            reminderRepository: reminderRepo,
            notificationScheduler: scheduler
        )

        await #expect(throws: ReminderError.reminderNotFound) {
            try await sut.deleteReminder(id: UUID())
        }

        let cancelled = await scheduler.cancelledReminderIDs
        #expect(cancelled.isEmpty)
    }

    // MARK: - PlanTripViewModel Reminder Operations

    /// Verifies that ``PlanTripViewModel/removeReminder(_:)`` removes only the matching reminder
    /// and safely ignores unknown identifiers.
    ///
    /// - Precondition: Two reminders are added to ``PlanTripViewModel``.
    /// - Expected result: Removing an unknown UUID leaves both intact; removing the first leaves
    ///   only the second reminder.
    @Test("PlanTripViewModel should remove only the targeted reminder and ignore unknown ids")
    func removeReminderDeletesTargetAndIgnoresUnknownID() throws {
        let viewModel = makePlanTripViewModel()
        let firstID = try #require(viewModel.addReminder())
        viewModel.updateReminderName(id: firstID, name: "Passaporte")
        let secondID = try #require(viewModel.addReminder())

        viewModel.removeReminder(UUID())
        #expect(viewModel.reminders.map(\.id) == [firstID, secondID])

        viewModel.removeReminder(firstID)
        #expect(viewModel.reminders.map(\.id) == [secondID])
    }

    /// Verifies that ``PlanTripViewModel/setReminderOffset(_:_:)`` updates the reminder's offset
    /// and computes exact `date` and `time` relative to `startDate` at 09:00 across offsets.
    ///
    /// - Precondition: `startDate` is set to 2027-06-20.
    /// - Expected result: `.oneDay` schedules 2027-06-19 09:00, `.twoDays` schedules
    ///   2027-06-18 09:00, `.oneWeek` schedules 2027-06-13 09:00, `.twoWeeks` schedules
    ///   2027-06-06 09:00, and `.none` leaves date/time intact.
    @Test("PlanTripViewModel should recalculate date and time across offsets and preserve previous values on none")
    func setReminderOffsetRecalculatesAcrossOffsets() throws {
        let calendar = Calendar.current
        let tripStart = try #require(calendar.date(from: DateComponents(year: 2027, month: 6, day: 20, hour: 0, minute: 0)))

        let viewModel = makePlanTripViewModel()
        viewModel.startDate = tripStart
        let id = try #require(viewModel.addReminder())

        viewModel.setReminderOffset(id, .oneDay)
        var reminder = try #require(viewModel.reminders.first)
        #expect(calendar.component(.day, from: reminder.date) == 19)
        #expect(calendar.component(.hour, from: reminder.time) == 9)
        #expect(calendar.component(.minute, from: reminder.time) == 0)

        viewModel.setReminderOffset(id, .twoDays)
        reminder = try #require(viewModel.reminders.first)
        #expect(calendar.component(.day, from: reminder.date) == 18)
        #expect(calendar.component(.hour, from: reminder.time) == 9)
        #expect(calendar.component(.minute, from: reminder.time) == 0)

        viewModel.setReminderOffset(id, .oneWeek)
        reminder = try #require(viewModel.reminders.first)
        #expect(calendar.component(.day, from: reminder.date) == 13)
        #expect(calendar.component(.hour, from: reminder.time) == 9)
        #expect(calendar.component(.minute, from: reminder.time) == 0)

        viewModel.setReminderOffset(id, .twoWeeks)
        reminder = try #require(viewModel.reminders.first)
        #expect(calendar.component(.day, from: reminder.date) == 6)
        #expect(calendar.component(.hour, from: reminder.time) == 9)
        #expect(calendar.component(.minute, from: reminder.time) == 0)

        let previousDate = reminder.date
        let previousTime = reminder.time
        viewModel.setReminderOffset(id, .none)
        viewModel.setReminderOffset(UUID(), .oneDay)
        reminder = try #require(viewModel.reminders.first)
        #expect(reminder.offset == TripReminderOffset.none)
        #expect(reminder.date == previousDate)
        #expect(reminder.time == previousTime)
    }

    /// Verifies that reminders added before `startDate` is selected are recalculated once
    /// `startDate` is assigned.
    ///
    /// - Precondition: A reminder is added while `startDate` is `nil`.
    /// - Expected result: Setting `startDate` updates the reminder's `date` and `time` to match
    ///   its `.oneDay` offset (previous day at 09:00).
    @Test("PlanTripViewModel should recalculate reminders added before startDate is chosen")
    func refreshReminderDatesUpdatesRemindersAddedBeforeStartDate() throws {
        let calendar = Calendar.current
        let tripStart = try #require(calendar.date(from: DateComponents(year: 2027, month: 8, day: 10, hour: 0, minute: 0)))

        let viewModel = makePlanTripViewModel()
        _ = viewModel.addReminder()
        viewModel.startDate = tripStart

        let reminder = try #require(viewModel.reminders.first)
        #expect(calendar.component(.year, from: reminder.date) == 2027)
        #expect(calendar.component(.month, from: reminder.date) == 8)
        #expect(calendar.component(.day, from: reminder.date) == 9)
        #expect(calendar.component(.hour, from: reminder.time) == 9)
        #expect(calendar.component(.minute, from: reminder.time) == 0)
    }
}
