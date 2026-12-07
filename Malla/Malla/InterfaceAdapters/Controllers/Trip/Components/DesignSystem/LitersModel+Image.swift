//
//  LitersModel+Image.swift
//  Malla
//
//  [NOVO] Nome do asset de cada tamanho de bagagem (`Assets.xcassets/Images/*Baggage`).
//  Escolher imagem é decisão de apresentação, por isso a extensão vive em Controllers e a Entity
//  `LitersModel` (do Monge) continua sem conhecer assets.
//

import Foundation

extension LitersModel {
    var imageName: String {
        switch self {
        case .s: "SmallBaggage"
        case .m: "MediumBaggage"
        case .l: "LargeBaggage"
        case .xl: "ExtraLargeBaggage"
        }
    }
}
