//
//  IBGEService.swift
//  Malla
//
//  Created by Julio Sampaio on 07/12/26.
//

import Foundation

/// In-memory cache preventing redundant network fetches and JSON decoding per Brazilian state.
private actor IBGECityCache {
    private var storage: [UFModel: [Municipality]] = [:]
    
    func get(_ uf: UFModel) -> [Municipality]? { storage[uf] }
    func set(_ cities: [Municipality], for uf: UFModel) { storage[uf] = cities }
}

/// ``CityServiceProtocol`` implementation that fetches Brazilian municipalities from the IBGE
/// public API and caches decoded results in memory per state.
nonisolated final class IBGEService: CityServiceProtocol, Sendable {
    private let session: URLSession
    private let ownsSession: Bool
    private let cache = IBGECityCache()
    
    /// Creates an IBGE service using either a caller-provided or default `URLSession`.
    ///
    /// - Parameter session: Optional `URLSession` injected for testing; when `nil`, a dedicated
    ///   session with a 15-second request timeout is created and invalidated on deinitialization.
    init(session: URLSession? = nil) {
        if let session {
            self.session = session
            self.ownsSession = false
        } else {
            let config = URLSessionConfiguration.default
            config.timeoutIntervalForRequest = 15
            self.session = URLSession(configuration: config)
            self.ownsSession = true
        }
    }

    deinit {
        if ownsSession {
            session.finishTasksAndInvalidate()
        }
    }
    
    /// Fetches all municipalities for `uf` from cache or the IBGE localities endpoint.
    ///
    /// - Parameter uf: Brazilian federative unit whose municipalities should be fetched.
    /// - Returns: Decoded ``Municipality`` values ordered by name.
    func getCities(_ uf: UFModel) async throws -> [Municipality] {
        if let cached = await cache.get(uf) {
            return cached
        }
        
        let ufCode = uf.abbreviation
        guard let url = URL(string: "https://servicodados.ibge.gov.br/api/v1/localidades/estados/\(ufCode)/municipios?orderBy=nome") else {
            throw URLError(.badURL)
        }
        
        let (data, response) = try await session.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw URLError(.badServerResponse)
        }

        let dtos = try JSONDecoder().decode([IBGEMunicipalityDTO].self, from: data)
        let cities = dtos.map { Municipality(id: $0.id, name: $0.nome) }
        await cache.set(cities, for: uf)
        return cities
    }
}
