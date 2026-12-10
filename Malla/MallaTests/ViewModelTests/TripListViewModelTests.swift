//
//  TripListViewModelTests.swift
//  MallaTests
//

import Foundation
import Testing
@testable import Malla

/// Unit tests for ``TripListViewModel`` covering loading, filtering, deletion, and errors.
@MainActor
struct TripListViewModelTests {

    private func makeSUT(trips: [Trip] = []) -> (
        viewModel: TripListViewModel,
        get: SpyGetTripUseCase,
        delete: SpyDeleteTripUseCase
    ) {
        let get = SpyGetTripUseCase(trips: trips)
        let delete = SpyDeleteTripUseCase(source: get)
        return (
            TripListViewModel(getTrips: get, deleteTrip: delete, items: MockTripItemsRepository()),
            get,
            delete
        )
    }

    @Test("It should load the trips")
    func loadTrips() async {
        let trip = Fixture.trip()
        let (viewModel, _, _) = makeSUT(trips: [trip])

        await viewModel.loadTrips()

        #expect(viewModel.trips == [trip])
        #expect(viewModel.isLoading == false)
        #expect(viewModel.errorMessage == nil)
    }

    @Test("It should clear the list and expose a message when loading fails")
    func loadTripsFailure() async {
        let (viewModel, get, _) = makeSUT(trips: [Fixture.trip()])
        await viewModel.loadTrips()
        get.error = SpyError.failed

        await viewModel.loadTrips()

        #expect(viewModel.trips.isEmpty)
        #expect(viewModel.isLoading == false)
        #expect(viewModel.errorMessage == "Não foi possível carregar as viagens.")
    }

    @Test("It should filter trips by status and reason")
    func filteredTrips() async {
        let leisure = Fixture.trip(destination: "Natal", type: .freeTime)
        let work = Fixture.trip(destination: "Curitiba", type: .work)
        let done = Fixture.trip(destination: "Recife", type: .work, isReturnCompleted: true)
        let (viewModel, _, _) = makeSUT(trips: [leisure, work, done])
        await viewModel.loadTrips()

        #expect(viewModel.filteredTrips == [leisure, work])

        viewModel.typeFilter = .work
        #expect(viewModel.filteredTrips == [work])

        viewModel.showsDone = true
        #expect(viewModel.filteredTrips == [done])

        viewModel.typeFilter = .freeTime
        #expect(viewModel.filteredTrips.isEmpty)
    }

    @Test("It should delete a trip and reload the list")
    func deleteTrip() async {
        let first = Fixture.trip(destination: "Natal")
        let second = Fixture.trip(destination: "Recife")
        let (viewModel, get, delete) = makeSUT(trips: [first, second])
        await viewModel.loadTrips()

        await viewModel.delete(first)

        #expect(delete.deletedIDs == [first.id])
        #expect(get.callCount == 2)
        #expect(viewModel.trips == [second])
    }

    @Test("It should keep the list and expose a message when deleting fails")
    func deleteTripFailure() async {
        let trip = Fixture.trip()
        let (viewModel, _, delete) = makeSUT(trips: [trip])
        await viewModel.loadTrips()
        delete.error = SpyError.failed

        await viewModel.delete(trip)

        #expect(viewModel.trips == [trip])
        #expect(viewModel.errorMessage == "Não foi possível excluir a viagem.")
    }
}
