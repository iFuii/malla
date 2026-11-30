//
//  LitersModel.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 26/11/26.
//

/*
 //Como utilizar o modelo
 BaggageCardComponent(
     imageName: "LargeBaggage",
     name: "Mala 1",
     liters: .l // Chama o case .l ("G - 70L")
 )
 */


import Foundation

enum LitersModel: String, Codable {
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
}
 
