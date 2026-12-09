//
//  GetCitiesInputBoundary.swift
//  Malla
//
//  Created by Julio Sampaio on 07/12/26.
//

import Foundation

/// Input boundary for retrieving sorted municipalities for a Brazilian state.
protocol GetCitiesInputBoundary: Sendable {
    /// Fetches and returns municipalities for `uf` sorted alphabetically.
    ///
    /// - Parameter uf: Target Brazilian state.
    /// - Returns: Sorted list of ``Municipality`` values.
    func execute(uf: UFModel) async throws -> [Municipality]
}

