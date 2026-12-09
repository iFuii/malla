//
//  LitersModel.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 26/11/26.
//

import Foundation

/// Standard luggage capacity categories expressed in liters.
nonisolated enum LitersModel: String, Codable, Hashable, CaseIterable, Sendable {
    case s = "22L"
    case m = "40L"
    case l = "70L"
    case xl = "90L"

    var sizeCode: String {
        switch self {
        case .s: return "P"
        case .m: return "M"
        case .l: return "G"
        case .xl: return "GG"
        }
    }

    var formattedLabel: String {
        "\(sizeCode) - \(rawValue)"
    }

    /// Maximum volume capacity of this luggage size, in liters.
    var capacityLiters: Double {
        switch self {
        case .s: return 22
        case .m: return 40
        case .l: return 70
        case .xl: return 90
        }
    }
}
 
