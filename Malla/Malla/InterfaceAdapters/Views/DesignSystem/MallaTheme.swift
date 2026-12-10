//  Created by Felipe Colares Cardoso on 03/12/26.
//
//  MallaTheme.swift
//  Malla
//
//  Tokens do Design System (cores, dimensões e tipografia).
//

import SwiftUI
import UIKit

/// Visual tokens shared by the views: colors, dimensions and (through the `Font` extension)
/// typography.
///
/// This type belongs to the **Interface Adapters / Controllers** layer. It only holds
/// presentation values and knows nothing about Entities, Use Cases or SwiftData.
///
/// ## Colors and appearance
///
/// Most colors come from color sets in `Assets.xcassets/Colors`, so each one defines its own
/// light and dark value. Prefer these tokens over fixed colors (`.white`, `.black`) so the screens
/// follow the system appearance.
///
/// - Important: `Color("Name")` does not fail at build time when a color set is missing; the color
///   silently renders as clear. Keep the names below in sync with the asset catalog.
enum MallaTheme {

    // MARK: Colors (Assets.xcassets/Colors)

    /// Dark green / petrol: the brand's main text and icon color.
    ///
    /// Light mode `#002B34`, dark mode `#2F605C`.
    ///
    /// - Important: In dark mode this is the same color as the card fill (``card``), so text drawn
    ///   with it on a card becomes hard to read. Prefer ``titleNormal`` there.
    static let primary = Color("PrimaryColor")

    /// Action green: secondary text such as subtitles.
    ///
    /// Light mode `#2F605C`, dark mode `#B6CBB1` (it flips to a light tone to keep contrast).
    static let secondary = Color("SecondaryColor")

    /// Secondary text that must contrast with ``secondary`` surfaces.
    ///
    /// Light mode `#2F605C`, dark mode `#002B34`. Used for the selected-day marker in the range
    /// calendar.
    static let secondaryText = Color("SecondaryText")

    /// Main title color that adapts to the appearance.
    ///
    /// Near-black (`#1C1C1E`) in light mode and white (`#FEFFFF`) in dark mode. Also used as the
    /// fill of the "My Trips" banner, always paired with ``titleInvert`` for its text.
    static let titleNormal = Color("TitleNormal")

    /// The opposite of ``titleNormal``: white (`#FEFFFF`) in light mode and near-black
    /// (`#1C1C1E`) in dark mode.
    ///
    /// Use it for text drawn on a surface filled with ``titleNormal``.
    static let titleInvert = Color("TitleInvert")

    /// Dark petrol green (`#002B34`) used for high-contrast text on light green surfaces
    /// across both light and dark modes.
    static let DarkGreen = Color("DarkGreen")

    /// Brand green used for screen headers and actions (`#002B34` in light mode, `#B6CBB1` in dark mode).
    static let TitleGreen = Color("TitleGreen")

    /// Light green for fields, pills and the trip period.
    ///
    /// Light mode `#B6CBB1`, dark mode `#ADC2A8`. It is the same value as the "sage" color of the
    /// TravelChecklist; see ``sage``.
    static let tertiary = Color("TertiaryColor")

    /// Text color placed on ``tertiary`` surfaces.
    ///
    /// It reads the `TitleNormal` asset, so it is identical to ``titleNormal``. Used for the days
    /// of the range calendar.
    static let tertiaryText = Color("TitleNormal")

    /// Card fill in the tertiary green family.
    ///
    /// Light mode `#B6CBB1`, dark mode `#92A88D` (slightly darker than ``tertiary`` in dark mode).
    static let tertiaryCard = Color("TertiaryCard")

    /// Background of the interface.
    ///
    /// Light mode `#F9F8F4` (off-white), dark mode `#002B34` (petrol).
    static let background = Color("BackgroundColor")

    /// Highlight color from the color catalog, used by the "My Luggage" banner.
    ///
    /// The same light blue (`#B4DCE6`) in both light and dark mode.
    static let accent = Color("AccentColor")

    /// "Sage": an alias of ``tertiary``, kept because the design names this color that way.
    static let sage = tertiary

    /// Error and alert red (luggage too small, save failures).
    ///
    /// A fixed color (`rgb(0.65, 0.14, 0.14)`) that does not change with the appearance.
    static let danger = Color(red: 0.65, green: 0.14, blue: 0.14)

    /// Adaptive semantic error color for inline form validation and field borders.
    ///
    /// Maintains WCAG AA contrast against ``background`` in both Light Mode and Dark Mode,
    /// as well as Increased Contrast accessibility mode.
    static let error = Color(uiColor: UIColor { traits in
        switch (traits.userInterfaceStyle, traits.accessibilityContrast) {
        case (.dark, .high):
            return UIColor(red: 1.0, green: 0.62, blue: 0.60, alpha: 1.0)
        case (.dark, _):
            return UIColor(red: 1.0, green: 0.48, blue: 0.46, alpha: 1.0)
        case (_, .high):
            return UIColor(red: 0.55, green: 0.08, blue: 0.08, alpha: 1.0)
        default:
            return UIColor(red: 0.65, green: 0.14, blue: 0.14, alpha: 1.0)
        }
    })

    // MARK: Derived and system colors

    /// Fill of cards and pill-shaped rows.
    ///
    /// Comes from the `cardColor` asset: white (`#FEFFFF`) in light mode and `#2F605C` in dark
    /// mode.
    static let card = Color("cardColor")

    /// Inverted card foreground color for glass icon buttons.
    ///
    /// Comes from the `cardColorInvert` asset: `#2F605C` in light mode and `#FEFFFF` in dark mode.
    static let cardInvert = Color("cardColorInvert")

    /// Fixed brand green (`#2F605C`) across both light and dark modes, used for pill badges,
    /// active segmented controls, and the essentials card background.
    static let greenAny = Color("greenAny")

    /// Track fill for unselected segmented controls (`#E9E8E5` in light mode, `#1D3D47` in dark mode).
    static let unselected = Color("UnSelectedColor")

    /// Dimmed ``secondary`` (80% opacity) for captions and helper text.
    static let textSecondary = secondary.opacity(0.8)

    /// The "add" action green (the `+` icons), taken from the system so it adapts to the
    /// appearance and accessibility settings.
    static let add = Color(uiColor: .systemGreen)

    /// The "remove" action red (delete buttons), taken from the system so it adapts to the
    /// appearance and accessibility settings.
    static let remove = Color(uiColor: .systemRed)

    // MARK: Dimensions

    /// Horizontal screen margin and inner horizontal padding of rows and cards, in points.
    static let margin: CGFloat = 16

    /// Vertical space between the main sections of a screen, in points.
    static let sectionSpacing: CGFloat = 28

    /// Vertical space between items inside a section (cards, list entries), in points.
    static let itemSpacing: CGFloat = 12

    /// Corner radius of cards, in points.
    static let cardRadius: CGFloat = 24

    /// Corner radius of text fields and small panels, in points.
    static let fieldRadius: CGFloat = 12

    /// Height of the primary action button, in points.
    static let buttonHeight: CGFloat = 50

    /// Minimum height of pill-shaped rows (add rows, selected luggage, settings rows), in points.
    static let rowHeight: CGFloat = 52

    /// Height of text input fields, in points.
    static let fieldHeight: CGFloat = 48
}

extension Font {

    /// Abhaya Libre Bold, used for titles.
    ///
    /// Falls back to the system serif font (bold, at 90% of the size) when the font is not
    /// included in the project, so the screens still render.
    ///
    /// - Parameter size: The font size in points.
    /// - Returns: The custom font when available, otherwise a system serif font.
    static func serif(_ size: CGFloat) -> Font {
        UIFont(name: "AbhayaLibre-Bold", size: size) != nil
            ? .custom("AbhayaLibre-Bold", size: size)
            : .system(size: size * 0.9, weight: .bold, design: .serif)
    }

    /// Plus Jakarta Sans Medium, used for body text.
    ///
    /// Falls back to the system font when the font is not included in the project.
    ///
    /// - Parameters:
    ///   - size: The font size in points.
    ///   - weight: The weight applied on top of the font. Defaults to `.medium`.
    /// - Returns: The custom font when available, otherwise the system font.
    static func jakarta(_ size: CGFloat, weight: Font.Weight = .medium) -> Font {
        UIFont(name: "PlusJakartaSans-Medium", size: size) != nil
            ? .custom("PlusJakartaSans-Medium", size: size).weight(weight)
            : .system(size: size, weight: weight)
    }
}
