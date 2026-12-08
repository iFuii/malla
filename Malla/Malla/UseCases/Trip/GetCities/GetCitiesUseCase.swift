//
//  GetCitiesUseCase.swift
//  Malla
//
//  Created by Julio Sampaio on 07/12/26.
//

import Foundation

struct GetCitiesUseCase: GetCitiesInputBoundary {
    private let service: any CityServiceProtocol
    
    init(service: any CityServiceProtocol) {
        self.service = service
    }
    
    func execute(uf: UFModel) async throws -> [Municipality] {
        let cities: [Municipality] = try await service.getCities(uf)
        return cities.sorted { (lhs: Municipality, rhs: Municipality) in
            lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
        }
    }
}
