//
//  CitySearchViewModel.swift
//  Malla
//
//  Created by Julio Sampaio on 08/12/26.
//

import Foundation
import Observation

/// View model managing municipality loading, accent/case-insensitive search, and debounced
/// filtering for ``CityPickerSheet``.
@MainActor
@Observable
final class CitySearchViewModel {

    /// Raw search query typed by the user.
    var query: String = "" {
        didSet {
            guard query != oldValue else { return }
            scheduleSearch()
        }
    }

    /// Filtered municipalities matching ``query`` (capped at 25 results for fast rendering).
    private(set) var results: [Municipality] = []

    /// Whether cities for the selected state are currently being fetched.
    private(set) var isLoading = false

    /// User-facing error message when cities fail to load, or `nil`.
    private(set) var errorMessage: String?

    /// Cached municipality paired with its accent-folded lowercase name for fast matching.
    private struct IndexedCity: Sendable {
        let municipality: Municipality
        let normalizedName: String
    }

    private let getCities: any GetCitiesInputBoundary
    private var indexedCities: [IndexedCity] = []
    private var fetchTask: Task<Void, Never>?
    private var filterTask: Task<Void, Never>?

    isolated deinit {
        fetchTask?.cancel()
        filterTask?.cancel()
    }

    /// Creates the city search view model.
    ///
    /// - Parameters:
    ///   - getCities: Use case boundary used to fetch municipalities for a Brazilian state.
    ///   - preloadedCities: Optional cached cities already loaded by a parent flow.
    ///   - errorMessage: Optional error message from a prior fetch attempt.
    init(
        getCities: any GetCitiesInputBoundary,
        preloadedCities: [Municipality] = [],
        errorMessage: String? = nil
    ) {
        self.getCities = getCities
        self.errorMessage = errorMessage
        if !preloadedCities.isEmpty {
            self.indexedCities = preloadedCities.map {
                IndexedCity(municipality: $0, normalizedName: Self.normalize($0.name))
            }
            self.results = Array(preloadedCities.prefix(25))
        }
    }

    /// Whitespace-trimmed search query used for manual fallback selection and empty-state copy.
    var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Whether ``query`` currently has any characters.
    var hasQuery: Bool {
        !query.isEmpty
    }

    /// Whether municipalities have already been loaded into the local search index.
    var hasLoadedCities: Bool {
        !indexedCities.isEmpty
    }

    /// Loads municipalities for `uf` and refreshes ``results``.
    ///
    /// - Parameter uf: Brazilian state to load, or `nil` to clear the index.
    func loadCities(for uf: UFModel?) async {
        fetchTask?.cancel()
        filterTask?.cancel()

        guard let uf else {
            indexedCities = []
            results = []
            errorMessage = nil
            return
        }

        isLoading = true
        errorMessage = nil

        let task = Task { [weak self] in
            guard let self else { return }
            do {
                let cities = try await self.getCities.execute(uf: uf)
                guard !Task.isCancelled else { return }

                self.indexedCities = cities.map {
                    IndexedCity(municipality: $0, normalizedName: Self.normalize($0.name))
                }
                self.performSearch(for: self.query)
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }
                self.indexedCities = []
                self.results = []
                self.errorMessage = "Não foi possível carregar as cidades."
            }
            self.isLoading = false
        }

        fetchTask = task
        await task.value
    }

    /// Clears ``query`` immediately and resets ``results`` to the unfiltered prefix.
    func clearQuery() {
        filterTask?.cancel()
        query = ""
        performSearch(for: "")
    }

    /// Cancels any in-flight search or fetch tasks when the picker sheet disappears.
    func cancelPendingTasks() {
        fetchTask?.cancel()
        filterTask?.cancel()
    }

    private func scheduleSearch() {
        filterTask?.cancel()
        let currentQuery = query

        if currentQuery.isEmpty {
            performSearch(for: "")
            return
        }

        filterTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(200))
            guard !Task.isCancelled, let self else { return }
            self.performSearch(for: currentQuery)
        }
    }

    private func performSearch(for rawQuery: String, limit: Int = 25) {
        let trimmed = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            results = Array(indexedCities.prefix(limit).map(\.municipality))
            return
        }

        let normalizedQuery = Self.normalize(trimmed)
        var matches: [Municipality] = []
        matches.reserveCapacity(min(limit, indexedCities.count))

        for item in indexedCities where item.normalizedName.contains(normalizedQuery) {
            matches.append(item.municipality)
            if matches.count == limit { break }
        }

        results = matches
    }

    private static let ptBRLocale = Locale(identifier: "pt_BR")

    private static func normalize(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: ptBRLocale)
    }
}
