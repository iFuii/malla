//
//  TripType.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 27/11/26.
//

import Foundation

/// Purpose category of a trip used for checklist generation and list filtering.
nonisolated enum TripType: String, Codable, Hashable, CaseIterable, Identifiable, Sendable {
    case freeTime = "Lazer"
    case work = "Trabalho"

    var id: String { rawValue }
}
