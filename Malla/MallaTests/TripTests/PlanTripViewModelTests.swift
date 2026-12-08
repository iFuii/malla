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

    @Test("It should update the reminder title for a matching reminder ID")
    func updateReminderNameUpdatesTitle() throws {
        let (viewModel, _, _, _) = makeSUT()
        viewModel.addReminder()
        let reminderID = try #require(viewModel.reminders.first?.id)

        viewModel.updateReminderName(id: reminderID, name: "Check-in do voo")

        #expect(viewModel.reminders.first?.title == "Check-in do voo")
        #expect(viewModel.isReminderNameInvalid(reminderID) == false)
        #expect(viewModel.reminderValidationError == nil)
    }

    @Test("It should ignore reminder name updates for an unknown ID")
    func updateReminderNameIgnoresUnknownID() throws {
        let (viewModel, _, _, _) = makeSUT()
        viewModel.addReminder()
        let existingTitle = try #require(viewModel.reminders.first?.title)

        viewModel.updateReminderName(id: UUID(), name: "Outro nome")

        #expect(viewModel.reminders.first?.title == existingTitle)
    }

    @Test("It should invalidate the form and prevent saving when an active reminder has a blank name")
    func blankReminderNameInvalidatesFormAndPreventsSaving() async throws {
        let (viewModel, createTrip, _, luggage) = makeSUT()
        await fillValidForm(viewModel, luggageID: luggage.id)
        viewModel.addReminder()
        let reminderID = try #require(viewModel.reminders.first?.id)

        viewModel.updateReminderName(id: reminderID, name: "   \n  ")

        #expect(viewModel.isReminderNameInvalid(reminderID))
        #expect(viewModel.reminderValidationError == "Informe um nome para cada lembrete.")
        #expect(viewModel.isValid == false)

        let savedTrip = await viewModel.generateList()
        #expect(savedTrip == nil)
        #expect(createTrip.createdTrips.isEmpty)
    }

    @Test("It should allow saving when a reminder with blank name has offset set to none")
    func reminderWithNoneOffsetAndBlankNameDoesNotBlockSaving() async throws {
        let (viewModel, createTrip, _, luggage) = makeSUT()
        await fillValidForm(viewModel, luggageID: luggage.id)
        viewModel.addReminder()
        let reminderID = try #require(viewModel.reminders.first?.id)

        viewModel.updateReminderName(id: reminderID, name: "   ")
        viewModel.setReminderOffset(reminderID, .none)

        #expect(viewModel.isReminderNameInvalid(reminderID) == false)
        #expect(viewModel.reminderValidationError == nil)
        #expect(viewModel.isValid)

        let savedTrip = try #require(await viewModel.generateList())
        #expect(savedTrip.reminders.isEmpty)
        #expect(createTrip.createdTrips.count == 1)
    }

    @Test("It should sanitize and persist edited reminder names when creating a trip")
    func generateListSanitizesAndPersistsEditedReminderNames() async throws {
        let (viewModel, createTrip, _, luggage) = makeSUT()
        await fillValidForm(viewModel, luggageID: luggage.id)

        viewModel.addReminder()
        viewModel.addReminder()
        let firstID = viewModel.reminders[0].id
        let secondID = viewModel.reminders[1].id

        viewModel.updateReminderName(id: firstID, name: "  Levar passaporte\n  ")
        viewModel.updateReminderName(id: secondID, name: "  Confirmar hotel ")

        let savedTrip = try #require(await viewModel.generateList())

        #expect(savedTrip.reminders.map(\.title) == ["Levar passaporte", "Confirmar hotel"])
        #expect(savedTrip.reminders.allSatisfy { $0.tripID == savedTrip.id })

        let persistedTrip = try #require(createTrip.createdTrips.first)
        #expect(persistedTrip.reminders.map(\.title) == ["Levar passaporte", "Confirmar hotel"])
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
