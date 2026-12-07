//
//  SearchTripsInputBoundary.swift
//  Malla
//
//  [NOVO] Porta de entrada da busca de viagens (aba Buscar).
//

import Foundation

protocol SearchTripsInputBoundary: Sendable {
    func searchTrips(query: String) async throws -> [Trip]
}
