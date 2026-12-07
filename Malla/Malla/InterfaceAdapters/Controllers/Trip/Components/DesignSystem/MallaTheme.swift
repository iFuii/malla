 //  Created by Felipe Colares Cardoso on 03/12/26.
//
//  MallaTheme.swift
//  Malla
//
//  Tokens do Design System (cores, dimensões e tipografia).
//

import SwiftUI
import UIKit

/// Tokens visuais compartilhados pelas Views.
///
/// Camada **Interface Adapters / Controllers**. Só contém valores de apresentação;
/// não conhece Entities, Use Cases nem SwiftData.
enum MallaTheme {

    // MARK: Cores (Assets.xcassets/Colors)

    /// Verde escuro / petróleo.
    static let primary = Color("PrimaryColor")

    /// Verde de ação.
    static let secondary = Color("SecondaryColor")

    /// Verde claro (campos, pílulas, período). Mesmo valor da "sálvia" do TravelChecklist.
    static let tertiary = Color("TertiaryColor")

    /// Fundo da interface.
    static let background = Color("BackgroundColor")

    // [NOVO] Tokens usados pelas telas de checklist/formulários.
    /// Cor de destaque do catálogo de cores (banner de "Minhas Bagagens").
    static let accent = Color("AccentColor")
    /// "Sálvia": alias de `tertiary`, mantido porque o design nomeia essa cor assim.
    static let sage = tertiary
    /// Vermelho de erro/alerta (mala pequena demais, falhas ao salvar).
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

    /// Abhaya Libre Bold (títulos). Cai para a serifada do sistema se a fonte não estiver no projeto.
    static func serif(_ size: CGFloat) -> Font {
        UIFont(name: "AbhayaLibre-Bold", size: size) != nil
            ? .custom("AbhayaLibre-Bold", size: size)
            : .system(size: size * 0.9, weight: .bold, design: .serif)
    }

    /// Plus Jakarta Sans Medium (textos). Cai para a fonte do sistema se não estiver no projeto.
    static func jakarta(_ size: CGFloat, weight: Font.Weight = .medium) -> Font {
        UIFont(name: "PlusJakartaSans-Medium", size: size) != nil
            ? .custom("PlusJakartaSans-Medium", size: size).weight(weight)
            : .system(size: size, weight: weight)
    }
}
