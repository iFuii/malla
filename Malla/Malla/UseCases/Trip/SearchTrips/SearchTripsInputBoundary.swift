//
//  SearchTripsInputBoundary.swift
//  Malla
//
//  [NOVO] Porta de entrada da busca de viagens (aba Buscar).
//

import Foundation

/// Input boundary for searching persisted trips by query string.
protocol SearchTripsInputBoundary: Sendable {
    /// Filters trips matching `query` across name, origin, destination, and state codes.
    ///
    /// - Parameter query: User search text.
    /// - Returns: Matching ``Trip`` entities.
    func searchTrips(query: String) async throws -> [Trip]
}
