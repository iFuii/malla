//
//  SearchViewModel.swift
//  Malla
//

import Foundation
import Observation

/// View model for the Search tab, managing the search query, search bar focus state,
/// and matching trip and luggage results.
@MainActor
@Observable
final class SearchViewModel {

    /// Text typed by the user in the search bar.
    var searchText = ""

    /// Whether the search bar is currently presented and focused.
    var isSearchPresented = false

    /// Trips matching the latest search query.
    private(set) var trips: [Trip] = []

    /// Luggages matching the latest search query.
    private(set) var luggage: [Luggage] = []

    private let searchTrips: any SearchTripsInputBoundary
    private let getLuggage: any GetLuggageInputBoundary

    /// Creates the search view model.
    ///
    /// - Parameters:
    ///   - searchTrips: Use case boundary used to search trips.
    ///   - getLuggage: Use case boundary used to load registered luggages.
    init(searchTrips: any SearchTripsInputBoundary, getLuggage: any GetLuggageInputBoundary) {
        self.searchTrips = searchTrips
        self.getLuggage = getLuggage
    }

    /// Whether ``searchText`` contains only whitespace or is empty.
    var isQueryEmpty: Bool {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Whether both ``trips`` and ``luggage`` results are currently empty.
    var hasNoResults: Bool {
        trips.isEmpty && luggage.isEmpty
    }

    /// Runs a search using the current ``searchText`` value.
    func search() async {
        await search(searchText)
    }

    /// Searches trips and luggages matching `query`.
    ///
    /// - Parameter query: Raw query string typed by the user.
    func search(_ query: String) async {
        do {
            let matchingTrips = try await searchTrips.searchTrips(query: query)
            guard !Task.isCancelled else { return }
            let allLuggage = (try await getLuggage.getAllLuggages()) ?? []
            guard !Task.isCancelled else { return }
            let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
            trips = matchingTrips
            luggage = term.isEmpty ? allLuggage : allLuggage.filter { $0.name.localizedStandardContains(term) }
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled else { return }
            trips = []
            luggage = []
        }
    }
}
