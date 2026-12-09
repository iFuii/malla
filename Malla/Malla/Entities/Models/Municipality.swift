//
//  Municipality.swift
//  Malla
//
//  Created by Julio Sampaio on 07/12/26.
//

import Foundation

/// Domain entity representing a Brazilian municipality returned by the city lookup service.
nonisolated struct Municipality: Identifiable, Decodable, Hashable, Sendable {
    /// IBGE numeric municipality identifier.
    let id: Int
    /// Official municipality display name.
    let name: String
}
