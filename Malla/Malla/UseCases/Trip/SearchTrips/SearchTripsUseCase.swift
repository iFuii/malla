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

struct SearchTripsUseCase: SearchTripsInputBoundary {

    private let repository: any TripRepository

    init(repository: any TripRepository) {
        self.repository = repository
    }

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
