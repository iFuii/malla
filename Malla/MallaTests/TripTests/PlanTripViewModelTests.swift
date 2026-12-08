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

    @Test("It should add a new reminder with an empty title and default offset")
    func addReminderStartsWithEmptyTitle() throws {
        let (viewModel, _, _, _) = makeSUT()

        let addedID = viewModel.addReminder()

        #expect(viewModel.reminders.count == 1)
        let added = try #require(viewModel.reminders.first)
        #expect(added.id == addedID)
        #expect(added.title.isEmpty)
        #expect(added.offset == .oneDay)
    }

    @Test("It should allow adding multiple reminders in sequence even before filling previous names")
    func addMultipleRemindersInSequenceBeforeFillingNames() {
        let (viewModel, _, _, _) = makeSUT()

        let firstID = viewModel.addReminder()
        let secondID = viewModel.addReminder()
        let thirdID = viewModel.addReminder()

        #expect(viewModel.reminders.count == 3)
        #expect(viewModel.reminders.map(\.id) == [firstID, secondID, thirdID])
        #expect(viewModel.reminders.allSatisfy { $0.title.isEmpty })

        viewModel.updateReminderName(id: secondID, name: "Passaporte")
        #expect(viewModel.reminders[0].title.isEmpty)
        #expect(viewModel.reminders[1].title == "Passaporte")
        #expect(viewModel.reminders[2].title.isEmpty)
    }

    @Test("It should edit and sanitize the name of a newly added reminder without breaking form validity")
    func editAndCommitNewReminderName() async {
        let (viewModel, _, _, luggage) = makeSUT()
        await fillValidForm(viewModel, luggageID: luggage.id)

        let id = viewModel.addReminder()
        #expect(viewModel.isValid)

        viewModel.updateReminderName(id: id, name: "  ")
        #expect(viewModel.isValid)

        viewModel.updateReminderName(id: id, name: "  Check-in do voo\n ")
        viewModel.commitReminderName(id: id)
        viewModel.updateReminderName(id: UUID(), name: "Desconhecido")

        #expect(viewModel.reminders.count == 1)
        #expect(viewModel.reminders.first?.title == "Check-in do voo")
    }

    @Test("It should sanitize titles and discard blank or none-offset reminders on generateList")
    func generateListSanitizesAndDiscardsBlankOrNoneReminders() async throws {
        let (viewModel, createTrip, _, luggage) = makeSUT()
        await fillValidForm(viewModel, luggageID: luggage.id)

        let blankID = viewModel.addReminder()
        let validID = viewModel.addReminder()
        let noneOffsetID = viewModel.addReminder()

        viewModel.updateReminderName(id: blankID, name: "   \n  ")
        viewModel.updateReminderName(id: validID, name: "  Levar passaporte\n ")
        viewModel.setReminderOffset(validID, .twoHours)
        viewModel.updateReminderName(id: noneOffsetID, name: "Sem alerta")
        viewModel.setReminderOffset(noneOffsetID, .none)

        let savedTrip = try #require(await viewModel.generateList())

        #expect(savedTrip.reminders.map(\.title) == ["Levar passaporte"])
        #expect(savedTrip.reminders.first?.offset == .twoHours)
        #expect(savedTrip.reminders.allSatisfy { $0.tripID == savedTrip.id })

        let persistedTrip = try #require(createTrip.createdTrips.first)
        #expect(persistedTrip.reminders.map(\.title) == ["Levar passaporte"])
    }

    @Test("It should edit and preserve existing reminder names when updating a trip")
    func editExistingReminderNameAndPersistOnUpdate() async throws {
        let luggage = makeDefaultLuggage()
        let tripID = UUID()
        let existingReminder = Reminder(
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
            reminders: [existingReminder]
        )

        let (viewModel, _, updateTrip, _) = makeSUT(
            tripID: tripID,
            existingTrips: [existingTrip],
            luggages: [luggage]
        )

        await viewModel.load()
        viewModel.updateReminderName(id: existingReminder.id, name: "  Emitir cartão de embarque  ")

        let updatedTrip = try #require(await viewModel.generateList())

        #expect(updatedTrip.reminders.map(\.title) == ["Emitir cartão de embarque"])
        let persistedTrip = try #require(updateTrip.updatedTrips.first)
        #expect(persistedTrip.reminders.map(\.title) == ["Emitir cartão de embarque"])
    }
}
