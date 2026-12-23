//
//  PlanTripViewModelTests.swift
//  MallaTests
//

import Foundation
import Testing
@testable import Malla

/// Unit tests for ``PlanTripViewModel`` reminder scheduling, validation, and sanitization.
@MainActor
struct PlanTripViewModelTests {

    // MARK: - Mocks

    private final class MockGetTripUseCase: GetTripInputBoundary {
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

        func updateTrip(_ trip: Trip, reconcilingChecklist: Bool, checklistEdits: ChecklistEdits?) async throws -> Trip {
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

    @Test("Changing the date range preserves the itinerary when creating and editing a trip",
          arguments: [false, true])
    func itineraryIndependentOfPeriod(roundTrip: Bool) async throws {
        let (form, _, _, bag) = makeSUT()
        await fillValidForm(form, luggageID: bag.id)
        form.endDate = nil
        form.isRoundTrip = roundTrip
        let start = try #require(form.startDate)
        form.endDate = Calendar.current.date(byAdding: .day, value: 6, to: start)
        let trip = try #require(await form.generateList())
        #expect(trip.duration == 7)
        #expect(trip.isRoundTrip == roundTrip)

        let (editor, _, _, _) = makeSUT(tripID: trip.id, existingTrips: [trip], luggages: [bag])
        await editor.load()
        #expect(editor.isRoundTrip == roundTrip)
        editor.endDate = editor.startDate
        let edited = try #require(await editor.generateList())
        #expect(edited.duration == 1)
        #expect(edited.isRoundTrip == roundTrip)
    }

    @Test("Disabling reminders keeps their names and offsets when the form is reopened")
    func pauseReminders() async throws {
        let (form, _, _, bag) = makeSUT()
        await fillValidForm(form, luggageID: bag.id)
        #expect(!form.remindersEnabled)
        form.remindersEnabled = true
        let id = try #require(form.addReminder())
        form.updateReminderName(id: id, name: "Verificar passaporte")
        form.setReminderOffset(id, .twoDays)
        form.remindersEnabled = false
        let trip = try #require(await form.generateList())
        #expect(trip.activeReminders.isEmpty)
        #expect(trip.reminders.first?.id == id)

        let (editor, _, _, _) = makeSUT(tripID: trip.id, existingTrips: [trip], luggages: [bag])
        await editor.load()
        #expect(!editor.remindersEnabled)
        editor.remindersEnabled = true
        let edited = try #require(await editor.generateList())
        #expect(edited.activeReminders.first?.title == "Verificar passaporte")
        #expect(edited.activeReminders.first?.offset == .twoDays)
    }

    @Test("It should add a new reminder with an empty title and default offset")
    func addReminderStartsWithEmptyTitle() throws {
        let (viewModel, _, _, _) = makeSUT()

        let addedID = try #require(viewModel.addReminder())

        #expect(viewModel.reminders.count == 1)
        let added = try #require(viewModel.reminders.first)
        #expect(added.id == addedID)
        #expect(added.title.isEmpty)
        #expect(added.offset == .oneDay)
    }

    @Test("Adding another reminder requires a nonblank title, even before the field loses focus")
    func requireReminderNameBeforeAddingAnother() throws {
        let (viewModel, _, _, _) = makeSUT()

        #expect(viewModel.canAddReminder)
        let firstID = try #require(viewModel.addReminder())
        #expect(!viewModel.canAddReminder)
        #expect(viewModel.addReminder() == nil)
        viewModel.updateReminderName(id: firstID, name: "  \n\t ")
        #expect(!viewModel.canAddReminder)
        #expect(viewModel.addReminder() == nil)
        #expect(viewModel.reminders.map(\.id) == [firstID])

        viewModel.updateReminderName(id: firstID, name: "Passaporte")
        #expect(viewModel.canAddReminder)
        let secondID = try #require(viewModel.addReminder())
        #expect(!viewModel.canAddReminder)
        viewModel.removeReminder(secondID)
        #expect(viewModel.canAddReminder)
    }

    @Test("Clearing an earlier reminder blocks adding until the name is restored")
    func clearedReminderBlocksAddition() throws {
        let (model, _, _, _) = makeSUT()
        let first = try #require(model.addReminder())
        model.updateReminderName(id: first, name: "Passaporte")
        let second = try #require(model.addReminder())
        model.updateReminderName(id: second, name: "Check-in")

        model.updateReminderName(id: first, name: "")
        #expect(!model.canAddReminder)
        #expect(model.addReminder() == nil)
        model.updateReminderName(id: first, name: "Documentos")
        #expect(model.canAddReminder)
    }

    @Test("It should edit and sanitize the name of a newly added reminder without breaking form validity")
    func editAndCommitNewReminderName() async throws {
        let (viewModel, _, _, luggage) = makeSUT()
        await fillValidForm(viewModel, luggageID: luggage.id)

        let id = try #require(viewModel.addReminder())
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

        let validID = try #require(viewModel.addReminder())
        viewModel.updateReminderName(id: validID, name: "  Levar passaporte\n ")
        viewModel.setReminderOffset(validID, .twoDays)
        let noneOffsetID = try #require(viewModel.addReminder())
        viewModel.updateReminderName(id: noneOffsetID, name: "Sem alerta")
        viewModel.setReminderOffset(noneOffsetID, .none)
        let blankID = try #require(viewModel.addReminder())
        viewModel.updateReminderName(id: blankID, name: "   \n  ")

        let savedTrip = try #require(await viewModel.generateList())

        #expect(savedTrip.reminders.map(\.title) == ["Levar passaporte"])
        #expect(savedTrip.reminders.first?.offset == .twoDays)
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
        #expect(viewModel.remindersEnabled)
        viewModel.updateReminderName(id: existingReminder.id, name: "  Emitir cartão de embarque  ")

        let updatedTrip = try #require(await viewModel.generateList())

        #expect(updatedTrip.reminders.map(\.title) == ["Emitir cartão de embarque"])
        let persistedTrip = try #require(updateTrip.updatedTrips.first)
        #expect(persistedTrip.reminders.map(\.title) == ["Emitir cartão de embarque"])
    }

    @Test("It should calculate exact reminder date and time from startDate and offset even when startDate has afternoon time")
    func reminderDateAndTimeRecalculateFromStartDateAndOffset() async throws {
        let (viewModel, createTrip, _, luggage) = makeSUT()
        await fillValidForm(viewModel, luggageID: luggage.id)

        let calendar = Calendar.current
        var startComponents = DateComponents()
        startComponents.year = 2027
        startComponents.month = 3
        startComponents.day = 15
        startComponents.hour = 16
        startComponents.minute = 40
        let tripStart = try #require(calendar.date(from: startComponents))

        let reminderID = try #require(viewModel.addReminder())
        viewModel.updateReminderName(id: reminderID, name: "Chegar ao aeroporto")
        viewModel.setReminderOffset(reminderID, .twoDays)
        viewModel.startDate = tripStart
        viewModel.endDate = calendar.date(byAdding: .day, value: 2, to: tripStart)

        let savedTrip = try #require(await viewModel.generateList())
        let savedReminder = try #require(savedTrip.reminders.first)

        let dayComponents = calendar.dateComponents([.year, .month, .day], from: savedReminder.date)
        let timeComponents = calendar.dateComponents([.hour, .minute], from: savedReminder.time)
        #expect(dayComponents.year == 2027)
        #expect(dayComponents.month == 3)
        #expect(dayComponents.day == 13)
        #expect(timeComponents.hour == 9)
        #expect(timeComponents.minute == 0)
        #expect(createTrip.createdTrips.first?.reminders.first?.id == reminderID)
    }

    @Test("It should shift reminder date and time when editing trip startDate")
    func editingStartDateShiftsExistingReminderDate() async throws {
        let luggage = makeDefaultLuggage()
        let tripID = UUID()
        let calendar = Calendar.current
        let originalStart = calendar.date(byAdding: .day, value: 10, to: calendar.startOfDay(for: .now))!
        let newStart = calendar.date(byAdding: .day, value: 15, to: calendar.startOfDay(for: .now))!

        let existingReminder = Reminder(
            id: UUID(),
            date: originalStart,
            time: originalStart,
            title: "Separar passaporte",
            reminderDescription: "",
            tripID: tripID,
            offset: .oneDay
        )
        let existingTrip = Trip(
            id: tripID,
            name: "Florianópolis",
            date: originalStart,
            ufPicture: .sc,
            type: .freeTime,
            duration: 3,
            ufOrigin: .sp,
            ufDestination: .sc,
            origin: "São Paulo",
            destination: "Florianópolis",
            luggageIDs: [luggage.id],
            reminders: [existingReminder]
        )

        let (viewModel, _, updateTrip, _) = makeSUT(
            tripID: tripID,
            existingTrips: [existingTrip],
            luggages: [luggage]
        )

        await viewModel.load()
        viewModel.startDate = newStart
        viewModel.endDate = calendar.date(byAdding: .day, value: 2, to: newStart)

        let updatedTrip = try #require(await viewModel.generateList())
        let shiftedReminder = try #require(updatedTrip.reminders.first)

        let expectedDay = calendar.date(byAdding: .day, value: -1, to: newStart)!
        #expect(calendar.isDate(shiftedReminder.date, inSameDayAs: expectedDay))
        #expect(calendar.component(.hour, from: shiftedReminder.time) == 9)
        #expect(calendar.component(.minute, from: shiftedReminder.time) == 0)
        #expect(updateTrip.updatedTrips.first?.reminders.first?.date == shiftedReminder.date)
    }
}
