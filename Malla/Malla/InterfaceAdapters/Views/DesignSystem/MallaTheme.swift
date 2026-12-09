 //  Created by Felipe Colares Cardoso on 03/12/26.
//
//  MallaTheme.swift
//  Malla
//
//  Tokens do Design System (cores, dimensões e tipografia).
//

import SwiftUI
import UIKit

/// Visual design tokens (colors, spacing, radii, and heights) shared across views.
enum MallaTheme {

    // MARK: Colors (Assets.xcassets/Colors)

    /// Primary dark teal color.
    static let primary = Color("PrimaryColor")

    /// Secondary action green color.
    static let secondary = Color("SecondaryColor")

    /// Soft surface green used for fields, pills, and secondary containers.
    static let tertiary = Color("TertiaryColor")

    /// Main interface background color.
    static let background = Color("BackgroundColor")

    /// Accent color from the asset catalog.
    static let accent = Color("AccentColor")
    /// Alias for ``tertiary`` matching the design specification naming.
    static let sage = tertiary
    /// Destructive/error highlight color.
    static let danger = Color(red: 0.65, green: 0.14, blue: 0.14)

    // MARK: Derivadas e do sistema

    static let card = Color.white
    static let textSecondary = secondary.opacity(0.8)
    static let add = Color(uiColor: .systemGreen)
    static let remove = Color(uiColor: .systemRed)

    // MARK: Dimensões

    static let margin: CGFloat = 16
    static let sectionSpacing: CGFloat = 28
    static let itemSpacing: CGFloat = 12
    static let cardRadius: CGFloat = 24
    static let fieldRadius: CGFloat = 12
    static let buttonHeight: CGFloat = 50
    static let rowHeight: CGFloat = 52
    static let fieldHeight: CGFloat = 48
}

extension Font {

    /// Abhaya Libre Bold display font with a system serif fallback.
    static func serif(_ size: CGFloat) -> Font {
        UIFont(name: "AbhayaLibre-Bold", size: size) != nil
            ? .custom("AbhayaLibre-Bold", size: size)
            : .system(size: size * 0.9, weight: .bold, design: .serif)
    }

    /// Plus Jakarta Sans Medium body font with a system font fallback.
    static func jakarta(_ size: CGFloat, weight: Font.Weight = .medium) -> Font {
        UIFont(name: "PlusJakartaSans-Medium", size: size) != nil
            ? .custom("PlusJakartaSans-Medium", size: size).weight(weight)
            : .system(size: size, weight: weight)
    }
}
