//
//  CitySearchViewModelTests.swift
//  MallaTests
//

import Foundation
import Testing
@testable import Malla

/// Unit tests for ``CitySearchViewModel`` covering loading, accent-insensitive filtering, and errors.
@MainActor
struct CitySearchViewModelTests {

    private let cities = [
        Municipality(id: 1, name: "Santos"),
        Municipality(id: 2, name: "São Carlos"),
        Municipality(id: 3, name: "Campinas")
    ]

    @Test("It should load the cities of a state")
    func loadCities() async {
        let spy = SpyGetCitiesUseCase(cities: cities)
        let viewModel = CitySearchViewModel(getCities: spy)

        await viewModel.loadCities(for: .sp)

        #expect(spy.requestedUFs == [.sp])
        #expect(viewModel.results == cities)
        #expect(viewModel.isLoading == false)
        #expect(viewModel.errorMessage == nil)
    }

    @Test("It should suggest at most 25 cities")
    func limit() async {
        let many = (1...40).map { Municipality(id: $0, name: "City \($0)") }
        let viewModel = CitySearchViewModel(getCities: SpyGetCitiesUseCase(cities: many))

        await viewModel.loadCities(for: .sp)

        #expect(viewModel.results.count == 25)
    }

    @Test("It should filter the cities ignoring accents and case")
    func filter() async throws {
        let viewModel = CitySearchViewModel(getCities: SpyGetCitiesUseCase(cities: cities))
        await viewModel.loadCities(for: .sp)

        viewModel.query = "SAO"

        let filtered = try await waitUntil { viewModel.results.map(\.id) == [2] }
        #expect(filtered)
    }

    @Test("It should expose a message when loading fails")
    func failure() async {
        let spy = SpyGetCitiesUseCase()
        spy.error = SpyError.failed
        let viewModel = CitySearchViewModel(getCities: spy)

        await viewModel.loadCities(for: .sp)

        #expect(viewModel.results.isEmpty)
        #expect(viewModel.isLoading == false)
        #expect(viewModel.errorMessage == "Não foi possível carregar as cidades.")
    }

    @Test("It should clear the results when no state is selected")
    func noState() async {
        let viewModel = CitySearchViewModel(getCities: SpyGetCitiesUseCase(cities: cities))
        await viewModel.loadCities(for: .sp)

        await viewModel.loadCities(for: nil)

        #expect(viewModel.results.isEmpty)
        #expect(viewModel.errorMessage == nil)
    }

    @Test("It should support preloaded cities and immediate clearQuery reset")
    func preloadedAndClearQuery() async throws {
        let viewModel = CitySearchViewModel(
            getCities: SpyGetCitiesUseCase(),
            preloadedCities: cities
        )

        #expect(viewModel.hasLoadedCities)
        #expect(viewModel.results == cities)

        viewModel.query = "  camp  "
        #expect(viewModel.hasQuery)
        #expect(viewModel.trimmedQuery == "camp")

        let filtered = try await waitUntil { viewModel.results.map(\.id) == [3] }
        #expect(filtered)

        viewModel.clearQuery()
        #expect(viewModel.query.isEmpty)
        #expect(viewModel.hasQuery == false)
        #expect(viewModel.results == cities)
    }
}
