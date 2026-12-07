//
//  CityServiceProtocol.swift
//  Malla
//
//  Created by Julio Sampaio on 07/12/26.
//

import Foundation

protocol CityServiceProtocol {
    func getCities(_ uf: UFModel) async throws -> [Municipality]
}
