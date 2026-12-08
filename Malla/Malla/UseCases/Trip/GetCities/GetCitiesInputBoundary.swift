//
//  GetCitiesInputBoundary.swift
//  Malla
//
//  Created by Julio Sampaio on 07/12/26.
//

import Foundation

protocol GetCitiesInputBoundary: Sendable {
    func execute(uf: UFModel) async throws -> [Municipality]
}

