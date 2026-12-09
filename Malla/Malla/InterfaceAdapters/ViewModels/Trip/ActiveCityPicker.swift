//
//  ActiveCityPicker.swift
//  Malla
//
//  Created by Julio Sampaio on 07/12/26.
//

import Foundation

enum ActiveCityPicker: Identifiable {
    case origin
    case destination
    var id: Self { self }
}
