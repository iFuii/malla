//
//  PlanTripViewModelTests.swift
//  MallaTests
//

import Foundation
import Testing
@testable import Malla

@MainActor
struct PlanTripViewModelTests {

    // MARK: - Mocks

    private final class MockGetTripUseCase: GetTripInputBoudary {
        var trips: [Trip]

        init(trips: [Trip] = []) {
            self.trips = trips
        }

        func getTrip() async throws -> [Trip] {
            trips
        }
    }

    private final class MockCreateTripUseCase: CreateTripInputBoundary {
        private(set) var createdTrips: [Trip] = []

        func createTrip(_ trip: Trip) async throws {
            createdTrips.append(trip)
        }
    }

    private final class MockUpdateTripUseCase: UpdateTripInputBoundary {
        private(set) var updatedTrips: [Trip] = []

        func updateTrip(_ trip: Trip) async throws -> Trip {
            updatedTrips.append(trip)
            return trip
        }
    }

    private final class MockGetLuggageUseCase: GetLuggageInputBoundary {
        var luggages: [Luggage]

        init(luggages: [Luggage] = []) {
            self.luggages = luggages
        }

        func getAllLuggages() async throws -> [Luggage]? {
            luggages
        }

        func getLuggage(id: UUID) async throws -> Luggage? {
            luggages.first { $0.id == id }
        }
    }

    private final class MockGetCitiesUseCase: GetCitiesInputBoundary {
        func execute(uf: UFModel) async throws -> [Municipality] {
            []
        }
    }

    // MARK: - Helpers

    private func makeDefaultLuggage() -> Luggage {
        Luggage(id: UUID(), name: "Mala Média", liters: .m, occupation: 1.0)
    }

    private func makeSUT(
        tripID: UUID? = nil,
        existingTrips: [Trip] = [],
        luggages: [Luggage]? = nil
    ) -> (
        viewModel: PlanTripViewModel,
        createTrip: MockCreateTripUseCase,
        updateTrip: MockUpdateTripUseCase,
        defaultLuggage: Luggage
    ) {
        let defaultLuggage = makeDefaultLuggage()
        let availableLuggages = luggages ?? [defaultLuggage]
        let getTrips = MockGetTripUseCase(trips: existingTrips)
        let createTrip = MockCreateTripUseCase()
        let updateTrip = MockUpdateTripUseCase()
        let getLuggage = MockGetLuggageUseCase(luggages: availableLuggages)
        let getCities = MockGetCitiesUseCase()

        let viewModel = PlanTripViewModel(
            tripID: tripID,
            getTrips: getTrips,
            createTrip: createTrip,
            updateTrip: updateTrip,
            getLuggage: getLuggage,
            getCities: getCities
        )

        return (viewModel, createTrip, updateTrip, defaultLuggage)
    }

    private func fillValidForm(
        _ viewModel: PlanTripViewModel,
        luggageID: UUID
    ) async {
        await viewModel.loadLuggage()
        viewModel.originUF = .sp
        viewModel.origin = "São Paulo"
        viewModel.destinationUF = .rj
        viewModel.destination = "Rio de Janeiro"
        viewModel.startDate = Date.now.addingTimeInterval(86_400)
        viewModel.endDate = Date.now.addingTimeInterval(172_800)
        viewModel.type = .freeTime
        viewModel.setSelectedLuggageIDs([luggageID])
    }

    // MARK: - Tests

    @Test("It should start adding a reminder with an empty draft field and default offset")
    func startAddingReminderInitializesEmptyDraft() {
        let (viewModel, _, _, _) = makeSUT()

        viewModel.startAddingReminder()

        #expect(viewModel.isAddingReminder)
        #expect(viewModel.draftReminderName.isEmpty)
        #expect(viewModel.draftReminderOffset == .oneDay)
        #expect(viewModel.reminders.isEmpty)
    }

    @Test("It should sanitize and append a reminder when committing a non-blank draft")
    func commitReminderDraftSanitizesAndAddsReminder() throws {
        let (viewModel, _, _, _) = makeSUT()
        viewModel.startAddingReminder()
        viewModel.draftReminderName = "  Check-in do voo\n "
        viewModel.draftReminderOffset = .twoHours

        viewModel.commitReminderDraft()

        #expect(viewModel.isAddingReminder == false)
        #expect(viewModel.draftReminderName.isEmpty)
        #expect(viewModel.reminders.count == 1)

        let added = try #require(viewModel.reminders.first)
        #expect(added.title == "Check-in do voo")
        #expect(added.offset == .twoHours)
    }

    @Test("It should ignore blank draft names when committing a reminder")
    func commitReminderDraftIgnoresBlankName() {
        let (viewModel, _, _, _) = makeSUT()
        viewModel.startAddingReminder()
        viewModel.draftReminderName = "   \n  "

        viewModel.commitReminderDraft()

        #expect(viewModel.isAddingReminder == false)
        #expect(viewModel.draftReminderName.isEmpty)
        #expect(viewModel.reminders.isEmpty)
    }

    @Test("It should discard draft state when canceling reminder creation")
    func cancelAddingReminderDiscardsDraft() {
        let (viewModel, _, _, _) = makeSUT()
        viewModel.startAddingReminder()
        viewModel.draftReminderName = "Passaporte"
        viewModel.draftReminderOffset = .oneWeek

        viewModel.cancelAddingReminder()

        #expect(viewModel.isAddingReminder == false)
        #expect(viewModel.draftReminderName.isEmpty)
        #expect(viewModel.draftReminderOffset == .oneDay)
        #expect(viewModel.reminders.isEmpty)
    }

    @Test("It should update and sanitize an existing reminder name and ignore unknown IDs")
    func updateAndCommitExistingReminderName() throws {
        let (viewModel, _, _, _) = makeSUT()
        viewModel.startAddingReminder()
        viewModel.draftReminderName = "Passaporte"
        viewModel.commitReminderDraft()
        let reminderID = try #require(viewModel.reminders.first?.id)

        viewModel.updateReminderName(id: reminderID, name: "  Passaporte e visto\n ")
        viewModel.commitReminderName(id: reminderID)
        viewModel.updateReminderName(id: UUID(), name: "Outro")

        #expect(viewModel.reminders.count == 1)
        #expect(viewModel.reminders.first?.title == "Passaporte e visto")
    }

    @Test("It should commit an active draft and omit blank reminders when generating a trip")
    func generateListCommitsActiveDraftAndIgnoresBlankReminders() async throws {
        let (viewModel, createTrip, _, luggage) = makeSUT()
        await fillValidForm(viewModel, luggageID: luggage.id)

        viewModel.startAddingReminder()
        viewModel.draftReminderName = "Hotel"
        viewModel.commitReminderDraft()
        let clearedID = try #require(viewModel.reminders.first?.id)
        viewModel.updateReminderName(id: clearedID, name: "   ")

        viewModel.startAddingReminder()
        viewModel.draftReminderName = "  Levar passaporte  "
        viewModel.draftReminderOffset = .oneWeek

        let savedTrip = try #require(await viewModel.generateList())

        #expect(viewModel.isAddingReminder == false)
        #expect(savedTrip.reminders.map(\.title) == ["Levar passaporte"])
        #expect(savedTrip.reminders.first?.offset == .oneWeek)
        #expect(savedTrip.reminders.allSatisfy { $0.tripID == savedTrip.id })

        let persistedTrip = try #require(createTrip.createdTrips.first)
        #expect(persistedTrip.reminders.map(\.title) == ["Levar passaporte"])
    }

    @Test("It should preserve edited reminder names when updating an existing trip")
    func generateListPreservesEditedReminderNamesOnUpdate() async throws {
        let luggage = makeDefaultLuggage()
        let tripID = UUID()
        let reminder = Reminder(
            id: UUID(),
            date: Date.now,
            time: Date.now,
            title: "Alerta antigo",
            reminderDescription: "",
            tripID: tripID,
            offset: .oneDay
        )
        let existingTrip = Trip(
            id: tripID,
            name: "Rio de Janeiro",
            date: Date.now.addingTimeInterval(86_400),
            ufPicture: .rj,
            type: .freeTime,
            duration: 2,
            ufOrigin: .sp,
            ufDestination: .rj,
            origin: "São Paulo",
            destination: "Rio de Janeiro",
            luggageIDs: [luggage.id],
            reminders: [reminder]
        )

        let (viewModel, _, updateTrip, _) = makeSUT(
            tripID: tripID,
            existingTrips: [existingTrip],
            luggages: [luggage]
        )

        await viewModel.load()
        viewModel.updateReminderName(id: reminder.id, name: "  Emitir cartão de embarque  ")

        let updatedTrip = try #require(await viewModel.generateList())

        #expect(updatedTrip.reminders.map(\.title) == ["Emitir cartão de embarque"])
        let persistedTrip = try #require(updateTrip.updatedTrips.first)
        #expect(persistedTrip.reminders.map(\.title) == ["Emitir cartão de embarque"])
    }
}
