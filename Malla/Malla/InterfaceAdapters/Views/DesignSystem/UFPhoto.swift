//
//  UFPhoto.swift
//  Malla
//
//  [NOVO] Foto do estado de destino exibida no fundo dos cards de viagem.
//

import SwiftUI
import UIKit

/// Resolves and caches the image set name available in `Assets.xcassets/Images/Photos` for each state.
@MainActor
enum UFPhotoCatalog {
    private static var cache: [UFModel: String?] = [:]

    static func imageName(for uf: UFModel) -> String? {
        if let cached = cache[uf] { return cached }
        let found = [uf.photoAssetName, uf.assetName].first { UIImage(named: $0) != nil }
        cache[uf] = .some(found)
        return found
    }
}

/// Card background rendering the state's photo or a branded gradient fallback when unavailable.
struct UFPhotoBackground: View {
    let uf: UFModel

    var body: some View {
        if let name = UFPhotoCatalog.imageName(for: uf) {
            Image(name)
                .resizable()
                .scaledToFill()
                .accessibilityHidden(true)
        } else {
            ZStack {
                LinearGradient(colors: [MallaTheme.sage, MallaTheme.secondary],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                Image(systemName: "mappin.and.ellipse")
                    .font(.system(size: 54))
                    .foregroundStyle(.white.opacity(0.35))
            }
            .accessibilityHidden(true)
        }
    }
}
