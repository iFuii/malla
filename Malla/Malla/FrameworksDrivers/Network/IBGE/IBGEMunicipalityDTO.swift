//
//  IBGEMunicipalityDTO.swift
//  Malla
//
//  Created by Julio Sampaio on 07/12/26.
//

import Foundation

/// Data transfer object matching the IBGE localities API JSON payload for a municipality.
public nonisolated struct IBGEMunicipalityDTO: Decodable {
    /// IBGE numeric municipality code.
    let id: Int
    /// Municipality name as returned by the IBGE API (`nome`).
    let nome: String
}
