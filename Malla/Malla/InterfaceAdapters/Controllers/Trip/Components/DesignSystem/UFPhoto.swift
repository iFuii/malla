//
//  UFPhoto.swift
//  Malla
//
//  [NOVO] Foto do estado de destino exibida no fundo dos cards de viagem.
//

import SwiftUI
import UIKit

/// Resolve (e guarda em cache) qual imageset existe para cada estado.
/// O catálogo `Images/Photos` não tem Rio Grande do Norte nem Roraima, e Goiás está como
/// "goiais": em vez de mostrar um card vazio, a View usa um fundo em degradê quando não há foto.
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

/// Fundo do card: foto do estado ou degradê de marca quando não existe foto.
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
