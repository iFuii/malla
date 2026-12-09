//
//  CityServiceProtocol.swift
//  Malla
//
//  Created by Julio Sampaio on 07/12/26.
//

import Foundation

/// External service abstraction for fetching Brazilian municipalities by state (`UFModel`).
protocol CityServiceProtocol {
    /// Fetches all municipalities belonging to the given Brazilian state.
    ///
    /// - Parameter uf: Target Brazilian state.
    /// - Returns: Unsorted array of ``Municipality`` values.
    func getCities(_ uf: UFModel) async throws -> [Municipality]
}
