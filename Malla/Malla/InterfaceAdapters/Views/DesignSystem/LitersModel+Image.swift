//
//  LitersModel+Image.swift
//  Malla
//
//  [NOVO] Nome do asset de cada tamanho de bagagem (`Assets.xcassets/Images/*Baggage`).
//  Escolher imagem é decisão de apresentação, por isso a extensão vive em Controllers e a Entity
//  `LitersModel` (do Monge) continua sem conhecer assets.
//

import Foundation

/// Presentation mapping from ``LitersModel`` capacity buckets to luggage illustration asset names.
extension LitersModel {
    /// Asset catalog image name representing this luggage size.
    var imageName: String {
        switch self {
        case .s: "SmallBaggage"
        case .m: "MediumBaggage"
        case .l: "LargeBaggage"
        case .xl: "ExtraLargeBaggage"
        }
    }
}
