//
//  PackingDoneView.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 03/12/26.
//
//
//  PackingDoneView.swift
//  Malla
//
//  Tela exibida ao concluir a lista de ida ("Boa Viagem!").
//

import SwiftUI

/// Tela de conclusão da etapa de ida.
///
/// Camada **Interface Adapters / Controllers**. A navegação é feita pelo
/// `Coordinator` recebido do ambiente.
struct PackingDoneView: View {

    @Environment(Coordinator.self)
    private var coordinator

    var body: some View {
        VStack(spacing: 0) {

            Spacer()

            luggageIllustration
                .frame(width: 240, height: 190)
                .accessibilityHidden(true)

            Text("Boa Viagem!")
                .font(.serif(30))
                .foregroundStyle(MallaTheme.TitleGreen)
                .padding(.top, 28)

            Text("Quando chegar a hora de voltar, vamos lembrar você dos itens que precisa levar para não deixar nada para trás!")
                .font(.jakarta(14))
                .foregroundStyle(MallaTheme.TitleGreen)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
                .padding(.top, 12)

            Spacer()
            Spacer()

            PrimaryButton("Prosseguir") {
                coordinator.popToRoot()
            }
            .padding(.bottom, 32)
        }
        .frame(maxWidth: .infinity)
        .background(MallaTheme.background.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
    }

    /// Pilha de malas montada com os assets de bagagem do projeto.
    private var luggageIllustration: some View {
        ZStack {
            Image("ExtraLargeBaggage")
                .resizable().scaledToFit().frame(width: 130)
                .offset(x: 62, y: -34)

            Image("LargeBaggage")
                .resizable().scaledToFit().frame(width: 90)
                .offset(x: -6, y: -10)

            Image("MediumBaggage")
                .resizable().scaledToFit().frame(width: 110)
                .offset(x: -66, y: 30)

            Image("SmallBaggage")
                .resizable().scaledToFit().frame(width: 62)
                .offset(x: 70, y: 40)
        }
    }
}

#Preview {
    PackingDoneView()
        .environment(Coordinator())
}
