//
//  SearchViewModel.swift
//  Malla
//
//  [NOVO] ViewModel da aba Buscar: pesquisa viagens (por `SearchTripsInputBoundary`) e
//  bagagens (por `GetLuggageInputBoundary`, do Leonardo) com o mesmo termo digitado.
//

import Foundation
import Observation

@MainActor
@Observable
final class SearchViewModel {

    private(set) var trips: [Trip] = []
    private(set) var luggage: [Luggage] = []

    private let searchTrips: any SearchTripsInputBoundary
    private let getLuggage: any GetLuggageInputBoundary

    init(searchTrips: any SearchTripsInputBoundary, getLuggage: any GetLuggageInputBoundary) {
        self.searchTrips = searchTrips
        self.getLuggage = getLuggage
    }

    func search(_ query: String) async {
        do {
            trips = try await searchTrips.searchTrips(query: query)
            let allLuggage = (try await getLuggage.getAllLuggages()) ?? []
            let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
            luggage = term.isEmpty ? allLuggage : allLuggage.filter { $0.name.localizedStandardContains(term) }
        } catch {
            trips = []
            luggage = []
        }
    }
}
