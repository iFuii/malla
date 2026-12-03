//  Created by Felipe Colares Cardoso on 03/12/26.
//
//
//  SplashView.swift
//  Malla
//
//  Tela de abertura.
//

import SwiftUI

/// Tela de abertura do app.
///
/// Camada **Interface Adapters / Controllers**. Puramente visual: não conhece
/// presenters nem navegação.
struct SplashView: View {

    var body: some View {
        ZStack {
            MallaTheme.background
                .ignoresSafeArea()

            Text("Logo")
                .font(.serif(40))
                .foregroundStyle(MallaTheme.primary)
        }
    }
}

#Preview {
    SplashView()
}
