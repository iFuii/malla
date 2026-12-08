//
//  GetCitiesUseCase.swift
//  Malla
//
//  Created by Julio Sampaio on 07/12/26.
//

import Foundation

nonisolated struct GetCitiesUseCase: GetCitiesInputBoundary {
    private let service: any CityServiceProtocol
    
    init(service: any CityServiceProtocol) {
        self.service = service
    }
    
    func execute(uf: UFModel) async throws -> [Municipality] {
        let cities = try await service.getCities(uf)
        return cities.sorted {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }
}
