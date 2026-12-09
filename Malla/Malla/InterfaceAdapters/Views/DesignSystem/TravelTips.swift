//
//  TravelTips.swift
//  Malla
//

import SwiftUI
import TipKit

/// TipKit prompt introducing the trip creation button on the Trips tab.
nonisolated struct NewTripTip: Tip {
    var title: Text { Text("Planeje sua próxima viagem") }
    var message: Text? {
        Text("Adicione um destino e as datas para começar a organizar suas bagagens, lembretes e tudo o que precisa levar.")
    }
    var image: Image? { Image(systemName: "globe.americas") }
}

/// TipKit prompt introducing reusable luggage registration on the Luggages tab.
nonisolated struct ReuseLuggageTip: Tip {
    var title: Text { Text("Reutilize suas bagagens") }
    var message: Text? { Text("Cadastre suas malas uma vez e selecione-as ao planejar novas viagens.") }
    var image: Image? { Image(systemName: "suitcase.rolling") }
}

/// TipKit prompt introducing checklist edit mode on the Trip Checklist screen.
nonisolated struct OrganizeChecklistTip: Tip {
    var title: Text { Text("Organize cada mala") }
    var message: Text? { Text("Edite as malas e os itens que vão nelas.") }
    var image: Image? { Image(systemName: "list.clipboard") }
}

/// Custom TipKit visual style matching the Malla design system.
nonisolated struct AppTipStyle: TipViewStyle {
    @MainActor
    func makeBody(configuration: Configuration) -> some View {
        VStack(spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                configuration.image?
                    .font(.system(size: 30, weight: .light))
                    .foregroundStyle(MallaTheme.secondary)
                VStack(alignment: .leading, spacing: 4) {
                    configuration.title?.font(.system(size: 15, weight: .semibold)).foregroundStyle(MallaTheme.titleNormal)
                    configuration.message?.font(.system(size: 13)).foregroundStyle(.gray)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                Button { configuration.tip.invalidate(reason: .tipClosed) } label: {
                    Image(systemName: "xmark").font(.system(size: 11, weight: .bold)).foregroundStyle(.gray)
                        .frame(width: 28, height: 28).background(Circle().fill(.black.opacity(0.06)))
                }
                .accessibilityLabel("Fechar dica")
            }
            Button { configuration.tip.invalidate(reason: .actionPerformed) } label: {
                Text("Entendi").font(.system(size: 15, weight: .semibold)).foregroundStyle(MallaTheme.secondary)
                    .frame(maxWidth: .infinity).frame(height: 42)
                    .background(Capsule().fill(.black.opacity(0.06)))
            }
        }
        .buttonStyle(.plain).padding(16).frame(width: 280)
    }
}
