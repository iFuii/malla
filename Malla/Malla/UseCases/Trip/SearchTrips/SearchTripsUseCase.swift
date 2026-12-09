//
//  SearchTripsUseCase.swift
//  Malla
//
//  Filtra as viagens por nome, origem, destino e estado.
//  Reaproveita `TripRepository.get()` do Júlio: a regra de busca é de negócio (Use Case),
//  não do repositório nem da View.
//
//  [CHANGED] A busca por item do checklist saiu daqui. Os itens vivem em `TripItemModel` e são
//  lidos por `TripItemsRepository`; ler a viagem inteira para filtrar itens deixou de fazer sentido.
//

import Foundation

/// Searches trips by matching query text against name, origin, destination, and state codes.
struct SearchTripsUseCase: SearchTripsInputBoundary {

    private let repository: any TripRepository

    /// Creates the search-trips use case.
    ///
    /// - Parameter repository: Trip persistence boundary.
    init(repository: any TripRepository) {
        self.repository = repository
    }

    /// Returns all trips when `query` is blank, or trips matching `query` case- and diacritic-insensitively.
    ///
    /// - Parameter query: Search text typed by the user.
    /// - Returns: Filtered ``Trip`` entities.
    func searchTrips(query: String) async throws -> [Trip] {
        let value = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let trips = try await repository.get()
        guard !value.isEmpty else { return trips }

        return trips.filter { trip in
            trip.name.localizedStandardContains(value)
                || trip.origin.localizedStandardContains(value)
                || trip.destination.localizedStandardContains(value)
                || trip.ufOrigin.rawValue.localizedStandardContains(value)
                || trip.ufDestination.rawValue.localizedStandardContains(value)
        }
    }
}
