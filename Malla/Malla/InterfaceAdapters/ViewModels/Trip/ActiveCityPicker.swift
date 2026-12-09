//
//  ActiveCityPicker.swift
//  Malla
//
//  Created by Julio Sampaio on 07/12/26.
//

import Foundation

/// Identifies which city selection sheet (origin or destination) is currently active.
enum ActiveCityPicker: Identifiable {
    case origin
    case destination

    /// Unique identity for SwiftUI `.sheet(item:)` presentation.
    var id: Self { self }
}
