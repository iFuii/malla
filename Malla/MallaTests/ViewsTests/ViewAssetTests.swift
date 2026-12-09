//
//  ViewAssetTests.swift
//  MallaTests
//
//  Guards the asset names the views depend on.
//

import Testing
import UIKit
@testable import Malla

/// Asset catalog tests verifying that every luggage size, state photo, and theme color asset exists.
@MainActor
struct ViewAssetTests {

    @Test("Every luggage size should have an image", arguments: LitersModel.allCases)
    func luggageImage(size: LitersModel) {
        #expect(UIImage(named: size.imageName) != nil)
    }

    @Test("Every state should have a photo", arguments: UFModel.allCases)
    func statePhoto(uf: UFModel) {
        #expect(UFPhotoCatalog.imageName(for: uf) != nil)
    }

    @Test(
        "Every MallaTheme color token should exist in the asset catalog",
        arguments: [
            "PrimaryColor",
            "SecondaryColor",
            "SecondaryText",
            "TitleNormal",
            "TitleInvert",
            "DarkGreen",
            "TitleGreen",
            "TertiaryColor",
            "TertiaryCard",
            "BackgroundColor",
            "AccentColor",
            "cardColor",
            "cardColorInvert",
            "greenAny",
            "UnSelectedColor"
        ]
    )
    func themeColorAssetExists(name: String) {
        #expect(UIColor(named: name) != nil)
    }
}
