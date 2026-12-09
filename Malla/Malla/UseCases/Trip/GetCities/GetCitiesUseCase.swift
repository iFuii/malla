//
//  GetCitiesUseCase.swift
//  Malla
//
//  Created by Julio Sampaio on 07/12/26.
//

import Foundation

/// Fetches municipalities from ``CityServiceProtocol`` and sorts them using localized comparison.
nonisolated struct GetCitiesUseCase: GetCitiesInputBoundary {
    private let service: any CityServiceProtocol
    
    /// Creates the get-cities use case.
    ///
    /// - Parameter service: City service abstraction (for example ``IBGEService``).
    init(service: any CityServiceProtocol) {
        self.service = service
    }
    
    /// Retrieves municipalities for `uf` and returns them sorted by name.
    ///
    /// - Parameter uf: Target Brazilian state.
    /// - Returns: Alphabetically sorted array of ``Municipality`` entities.
    func execute(uf: UFModel) async throws -> [Municipality] {
        let cities = try await service.getCities(uf)
        return cities.sorted {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }
}
