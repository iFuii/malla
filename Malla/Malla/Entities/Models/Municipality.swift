//
//  Municipality.swift
//  Malla
//
//  Created by Julio Sampaio on 07/12/26.
//

import Foundation

nonisolated struct Municipality: Identifiable, Decodable, Hashable, Sendable {
    let id: Int
    let name: String
}
