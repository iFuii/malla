//
//  IBGEService.swift
//  Malla
//
//  Created by Julio Sampaio on 07/12/26.
//

import Foundation

final class IBGEService: CityServiceProtocol{

    func getCities(_ uf: UFModel) async throws -> [Municipality] {
        let ufCode = uf.abbreviation
        guard let url = URL(string: "https://servicodados.ibge.gov.br/api/v1/localidades/estados/\(ufCode)/municipios?orderBy=nome") else {
            throw URLError(.badURL)
        }
        
        let (data, response) = try await URLSession.shared.data(from: url)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw URLError(.badServerResponse)
        }
        
        let dtos = try JSONDecoder().decode([IBGEMunicipalityDTO].self, from: data)
        return dtos.map { Municipality(id: $0.id, name: $0.nome) }
        

    }

}
