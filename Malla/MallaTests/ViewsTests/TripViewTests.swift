//
//  TripViewTests.swift
//  MallaTests
//

import Foundation
import Testing
@testable import Malla

/// Integration tests for ``TripListView``, ``PlanTripView``, and ``ChecklistView`` hosted in SwiftUI.
@MainActor
@Suite(.serialized)
struct TripViewTests {

    @Test("TripListView should load on appear and reload when navigation returns to the root")
    func tripList() async throws {
        let get = SpyGetTripUseCase()
        let viewModel = TripListViewModel(
            getTrips: get,
            deleteTrip: SpyDeleteTripUseCase(source: get)
        )
        let coordinator = Coordinator()
        let host = try HostedView(TripListView(viewModel: viewModel), coordinator: coordinator)
        defer { host.close() }
        let appeared = try await waitUntil { get.callCount > 0 }
        #expect(appeared)

        get.trips = [Fixture.trip()]
        coordinator.push(.createTrip)
        try await HostedView.settle()
        coordinator.pop()

        let reloaded = try await waitUntil { viewModel.trips.count == 1 }
        #expect(reloaded)
    }

    @Test("SearchTripsView should search with the text typed in the search bar and focus it")
    func search() async throws {
        let search = SpySearchTripsUseCase()
        let viewModel = SearchViewModel(searchTrips: search, getLuggage: SpyGetLuggageUseCase())
        let coordinator = Coordinator()
        viewModel.searchText = "rio"
        let host = try HostedView(SearchTripsView(viewModel: viewModel), coordinator: coordinator)
        defer { host.close() }

        let first = try await waitUntil { search.queries.contains("rio") }
        #expect(first)

        viewModel.searchText = "natal"

        let second = try await waitUntil { search.queries.contains("natal") }
        #expect(second)
        let focused = try await waitUntil { viewModel.isSearchPresented }
        #expect(focused)
    }

    @Test("TripDetailView should load its trip when it appears")
    func checklist() async throws {
        let trip = Fixture.trip()
        let getItems = SpyGetTripItemsUseCase()
        let viewModel = ChecklistViewModel(
            tripID: trip.id,
            getTrips: SpyGetTripUseCase(trips: [trip]),
            updateTrip: SpyUpdateTripUseCase(),
            getLuggage: SpyGetLuggageUseCase(),
            getTripItems: getItems,
            createTripItem: SpyCreateTripItemUseCase(source: getItems),
            deleteTripItem: SpyDeleteTripItemUseCase(source: getItems),
            updateQuantity: SpyUpdateTripItemQuantityUseCase(source: getItems),
            updateChecked: SpyUpdateTripItemCheckedUseCase(source: getItems),
            saveEdits: SaveChecklistEditsUseCase(repository: MockTripItemsRepository())
        )

        let host = try HostedView(TripDetailView(checklistViewModel: viewModel) {
            PlanTripViewModel(tripID: trip.id, getTrips: SpyGetTripUseCase(trips: [trip]),
                              createTrip: SpyCreateTripUseCase(), updateTrip: SpyUpdateTripUseCase(),
                              getLuggage: SpyGetLuggageUseCase(), getCities: SpyGetCitiesUseCase())
        })
        defer { host.close() }

        let loaded = try await waitUntil { viewModel.state == .ready }
        #expect(loaded)
        #expect(viewModel.trip?.id == trip.id)
    }

    @Test("PlanTripView should load luggage and reload it after the creation sheet is dismissed")
    func planTrip() async throws {
        let luggage = SpyGetLuggageUseCase()
        let viewModel = PlanTripViewModel(tripID: nil,
                                          getTrips: SpyGetTripUseCase(),
                                          createTrip: SpyCreateTripUseCase(),
                                          updateTrip: SpyUpdateTripUseCase(),
                                          getLuggage: luggage,
                                          getCities: SpyGetCitiesUseCase())
        let coordinator = Coordinator()
        let host = try HostedView(PlanTripView(viewModel: viewModel), coordinator: coordinator)
        defer { host.close() }
        let appeared = try await waitUntil { luggage.getAllCallCount > 0 }
        #expect(appeared)

        let bag = Fixture.luggage()
        luggage.luggage = [bag]
        coordinator.presentSheet(.createBag)
        try await HostedView.settle()
        coordinator.dismissSheet()

        let reloaded = try await waitUntil { viewModel.selectedLuggageIDs == [bag.id] }
        #expect(reloaded)
    }

    @Test("SelectLuggageSheet should not confirm a selection just by appearing")
    func selectLuggageSheet() async throws {
        let bag = Fixture.luggage()
        var confirmations = 0
        let sheet = SelectLuggageSheet(luggage: [bag], initialSelection: [bag.id]) { _ in
            confirmations += 1
        }

        let host = try HostedView(sheet)
        defer { host.close() }
        try await HostedView.settle()

        #expect(confirmations == 0)
    }
}
