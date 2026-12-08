//
//  IBGEService.swift
//  Malla
//
//  Created by Julio Sampaio on 07/12/26.
//

import Foundation

/// Cache em memória para não baixar nem decodificar o mesmo estado duas vezes.
private actor IBGECityCache {
    private var storage: [UFModel: [Municipality]] = [:]
    
    func get(_ uf: UFModel) -> [Municipality]? { storage[uf] }
    func set(_ cities: [Municipality], for uf: UFModel) { storage[uf] = cities }
}

nonisolated final class IBGEService: CityServiceProtocol, Sendable {
    private let session: URLSession
    private let cache = IBGECityCache()
    
    init(session: URLSession? = nil) {
        if let session {
            self.session = session
        } else {
            let config = URLSessionConfiguration.default
            config.timeoutIntervalForRequest = 15
            self.session = URLSession(configuration: config)
        }
    }
    
    func getCities(_ uf: UFModel) async throws -> [Municipality] {
        if let cached = await cache.get(uf) {
            return cached
        }
        
        let ufCode = uf.abbreviation
        guard let url = URL(string: "https://servicodados.ibge.gov.br/api/v1/localidades/estados/\(ufCode)/municipios?orderBy=nome") else {
            throw URLError(.badURL)
        }
        
        do {
            let (data, response) = try await session.data(from: url)
            
            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode) else {
                throw URLError(.badServerResponse)
            }
            
            let dtos = try JSONDecoder().decode([IBGEMunicipalityDTO].self, from: data)
            let cities = dtos.map { Municipality(id: $0.id, name: $0.nome) }
            await cache.set(cities, for: uf)
            return cities
        } catch {
            print("❌ [IBGEService] Erro ao buscar cidades de \(ufCode):", error)
            throw error
        }
    }
}
