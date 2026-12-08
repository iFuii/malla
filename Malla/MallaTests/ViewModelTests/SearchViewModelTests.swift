//
//  SearchViewModelTests.swift
//  MallaTests
//

import Foundation
import Testing
@testable import Malla

@MainActor
struct SearchViewModelTests {

    private let backpack = Fixture.luggage(name: "Mochila Azul")
    private let suitcase = Fixture.luggage(name: "Mala Grande")

    private func makeSUT(trips: [Trip] = []) -> (
        viewModel: SearchViewModel,
        search: SpySearchTripsUseCase,
        luggage: SpyGetLuggageUseCase
    ) {
        let search = SpySearchTripsUseCase(trips: trips)
        let luggage = SpyGetLuggageUseCase(luggage: [backpack, suitcase])
        return (SearchViewModel(searchTrips: search, getLuggage: luggage), search, luggage)
    }

    @Test("It should forward the query and filter luggage by name, ignoring case and spaces")
    func searchByName() async {
        let trip = Fixture.trip()
        let (viewModel, search, _) = makeSUT(trips: [trip])

        await viewModel.search("  mochila ")

        #expect(search.queries == ["  mochila "])
        #expect(viewModel.trips == [trip])
        #expect(viewModel.luggage.map(\.id) == [backpack.id])
    }

    @Test("It should show all luggage for a blank query")
    func blankQuery() async {
        let (viewModel, _, _) = makeSUT()

        await viewModel.search("   ")

        #expect(viewModel.luggage.map(\.id) == [backpack.id, suitcase.id])
    }

    @Test("It should clear the results when a search fails")
    func searchFailure() async {
        let (viewModel, search, _) = makeSUT(trips: [Fixture.trip()])
        await viewModel.search("")
        search.error = SpyError.failed

        await viewModel.search("rio")

        #expect(viewModel.trips.isEmpty)
        #expect(viewModel.luggage.isEmpty)
    }
}
