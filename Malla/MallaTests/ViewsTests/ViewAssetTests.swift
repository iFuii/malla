//
//  ViewAssetTests.swift
//  MallaTests
//
//  Guards the asset names the views depend on.
//

import Testing
import UIKit
@testable import Malla

/// Asset catalog tests verifying that every luggage size and state image asset exists.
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
}
