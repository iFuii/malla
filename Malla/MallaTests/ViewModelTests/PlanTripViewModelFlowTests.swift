//
//  PlanTripViewModelFlowTests.swift
//  MallaTests
//
//  Covers what PlanTripViewModelTests (reminders) does not: loading, validation,
//  checklist generation, saving errors, luggage estimate and cities.
//

import Foundation
import Testing
@testable import Malla

@MainActor
struct PlanTripViewModelFlowTests {

    private struct SUT {
        let viewModel: PlanTripViewModel
        let create: SpyCreateTripUseCase
        let update: SpyUpdateTripUseCase
        let cities: SpyGetCitiesUseCase
        let createTripItem: SpyCreateTripItemUseCase
    }

    private func makeSUT(tripID: UUID? = nil, trips: [Trip] = [], luggage: [Luggage] = []) -> SUT {
        let create = SpyCreateTripUseCase()
        let update = SpyUpdateTripUseCase()
        let cities = SpyGetCitiesUseCase(cities: [Municipality(id: 1, name: "São Paulo"),
                                                  Municipality(id: 2, name: "Santos")])
        let createTripItem = SpyCreateTripItemUseCase()
        let viewModel = PlanTripViewModel(tripID: tripID,
                                          getTrips: SpyGetTripUseCase(trips: trips),
                                          createTrip: create,
                                          updateTrip: update,
                                          getLuggage: SpyGetLuggageUseCase(luggage: luggage),
                                          getCities: cities,
                                          createTripItem: createTripItem)
        return SUT(viewModel: viewModel, create: create, update: update, cities: cities, createTripItem: createTripItem)
    }

    private func fillForm(_ viewModel: PlanTripViewModel) async {
        await viewModel.load()
        viewModel.originUF = .sp
        viewModel.origin = "São Paulo"
        viewModel.destinationUF = .rj
        viewModel.destination = "  Rio de Janeiro  "
        let start = Calendar.current.startOfDay(for: .now).addingTimeInterval(5 * 86_400)
        viewModel.startDate = start
        viewModel.endDate = Calendar.current.date(byAdding: .day, value: 1, to: start)
        viewModel.type = .freeTime
    }

    @Test("It should start ready and invalid when creating a trip")
    func initialState() {
        let sut = makeSUT()

        #expect(sut.viewModel.state == .ready)
        #expect(sut.viewModel.isEditing == false)
        #expect(sut.viewModel.isValid == false)
        #expect(sut.viewModel.duration == 1)
        #expect(sut.viewModel.assessment == nil)
    }

    @Test("It should be not found when editing a trip that does not exist")
    func loadNotFound() async {
        let sut = makeSUT(tripID: UUID())
        #expect(sut.viewModel.state == .loading)

        await sut.viewModel.load()

        #expect(sut.viewModel.state == .notFound)
    }

    @Test("It should fill the form when editing a trip")
    func loadExisting() async {
        let bag = Fixture.luggage()
        let trip = Fixture.trip(luggageIDs: [bag.id])
        let sut = makeSUT(tripID: trip.id, trips: [trip], luggage: [bag])

        await sut.viewModel.load()

        #expect(sut.viewModel.state == .ready)
        #expect(sut.viewModel.destination == trip.destination)
        #expect(sut.viewModel.originUF == .sp)
        #expect(sut.viewModel.duration == trip.duration)
        #expect(sut.viewModel.selectedLuggageIDs == [bag.id])
        #expect(sut.viewModel.isValid)
    }

    @Test("It should create a trip with a generated checklist")
    func createTrip() async throws {
        let bag = Fixture.luggage()
        let sut = makeSUT(luggage: [bag])
        await fillForm(sut.viewModel)
        sut.viewModel.repeatChoice = .daily

        let trip = try #require(await sut.viewModel.generateList())

        #expect(sut.create.createdTrips == [trip])
        #expect(sut.update.updatedTrips.isEmpty)
        #expect(trip.destination == "Rio de Janeiro")
        #expect(trip.duration == 2)
        #expect(trip.recurrence == .daily)
        #expect(trip.luggageIDs == [bag.id])
        #expect(sut.createTripItem.requests.contains { $0.name == "Protetor solar" && $0.luggageID == bag.id })
    }

    @Test("It should not save an invalid form")
    func invalidForm() async {
        let sut = makeSUT()
        await fillForm(sut.viewModel) // no luggage available

        let trip = await sut.viewModel.generateList()

        #expect(trip == nil)
        #expect(sut.create.createdTrips.isEmpty)
    }

    @Test("It should show the domain error message when saving fails")
    func domainError() async {
        let sut = makeSUT(luggage: [Fixture.luggage()])
        await fillForm(sut.viewModel)
        sut.create.error = TripError.dateNotAllowed

        let trip = await sut.viewModel.generateList()

        #expect(trip == nil)
        #expect(sut.viewModel.errorMessage == TripError.dateNotAllowed.errorDescription)
    }

    @Test("It should show a generic message for an unknown error")
    func unknownError() async {
        let sut = makeSUT(luggage: [Fixture.luggage()])
        await fillForm(sut.viewModel)
        sut.create.error = SpyError.failed

        _ = await sut.viewModel.generateList()

        #expect(sut.viewModel.errorMessage == "Não foi possível salvar a viagem. Tente novamente.")
    }

    @Test("It should update the trip when editing without creating a duplicate")
    func editUpdatesExistingTrip() async throws {
        let bag = Fixture.luggage()
        let existing = Fixture.trip(luggageIDs: [bag.id])
        let sut = makeSUT(tripID: existing.id, trips: [existing], luggage: [bag])
        await sut.viewModel.load()

        let trip = try #require(await sut.viewModel.generateList())

        #expect(trip.id == existing.id)
        #expect(sut.update.updatedTrips.count == 1)
        #expect(sut.create.createdTrips.isEmpty)
    }

    @Test("It should persist the updated trip type when editing")
    func editPersistsUpdatedReason() async throws {
        let bag = Fixture.luggage()
        let existing = Fixture.trip(luggageIDs: [bag.id])
        let sut = makeSUT(tripID: existing.id, trips: [existing], luggage: [bag])
        await sut.viewModel.load()
        sut.viewModel.type = .work

        let trip = try #require(await sut.viewModel.generateList())

        #expect(trip.type == .work)
        #expect(sut.update.updatedTrips.first?.type == .work)
    }

    @Test("It should flag luggage that is too small", arguments: [(LitersModel.s, true), (LitersModel.xl, false)])
    func assessment(liters: LitersModel, isInsufficient: Bool) async {
        let sut = makeSUT(luggage: [Fixture.luggage(liters: liters)])

        await fillForm(sut.viewModel)

        #expect(sut.viewModel.assessment?.isInsufficient == isInsufficient)
    }

    @Test("It should ignore unknown luggage identifiers")
    func unknownLuggage() async {
        let bag = Fixture.luggage()
        let sut = makeSUT(luggage: [bag])
        await sut.viewModel.load()

        sut.viewModel.setSelectedLuggageIDs([UUID(), bag.id])

        #expect(sut.viewModel.selectedLuggageIDs == [bag.id])
    }

    @Test("It should clear the typed city and load the cities when the origin state changes")
    func originState() async {
        let sut = makeSUT()
        sut.viewModel.origin = "Old city"

        await sut.viewModel.updateOriginUF(.sp)

        #expect(sut.viewModel.origin.isEmpty)
        #expect(sut.cities.requestedUFs == [.sp])
        #expect(sut.viewModel.originCities.count == 2)
        #expect(sut.viewModel.filteredOriginCities(query: "sao").map(\.id) == [1])
    }

    @Test("It should expose a message when the destination cities cannot be loaded")
    func citiesFailure() async {
        let sut = makeSUT()
        sut.cities.error = SpyError.failed

        await sut.viewModel.updateDestinationUF(.rj)

        #expect(sut.viewModel.destinationCities.isEmpty)
        #expect(sut.viewModel.isLoadingDestinationCities == false)
        #expect(sut.viewModel.destinationCitiesError != nil)
    }
}
