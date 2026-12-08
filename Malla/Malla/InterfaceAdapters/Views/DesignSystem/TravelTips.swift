//
//  TravelTips.swift
//  Malla
//
//  [NOVO] Dicas (TipKit) das telas principais e utilitário para fechar o teclado ao tocar fora.
//  Camada Interface Adapters / Controllers: é só apresentação.
//
//  Configuração necessária: `Tips.configure(...)` é chamado em `MallaApp` (ver documentação).
//

import SwiftUI
import TipKit
import UIKit

nonisolated struct NewTripTip: Tip {
    var title: Text { Text("Planeje sua próxima viagem") }
    var message: Text? {
        Text("Adicione um destino e as datas para começar a organizar suas bagagens, lembretes e tudo o que precisa levar.")
    }
    var image: Image? { Image(systemName: "globe.americas") }
}

nonisolated struct ReuseLuggageTip: Tip {
    var title: Text { Text("Reutilize suas bagagens") }
    var message: Text? { Text("Cadastre suas malas uma vez e selecione-as ao planejar novas viagens.") }
    var image: Image? { Image(systemName: "suitcase.rolling") }
}

nonisolated struct OrganizeChecklistTip: Tip {
    var title: Text { Text("Organize cada mala") }
    var message: Text? { Text("Edite as malas e os itens que vão nelas.") }
    var image: Image? { Image(systemName: "list.clipboard") }
}

nonisolated struct AppTipStyle: TipViewStyle {
    @MainActor
    func makeBody(configuration: Configuration) -> some View {
        VStack(spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                configuration.image?
                    .font(.system(size: 30, weight: .light))
                    .foregroundStyle(MallaTheme.secondary)
                VStack(alignment: .leading, spacing: 4) {
                    configuration.title?.font(.system(size: 15, weight: .semibold)).foregroundStyle(.black)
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

nonisolated enum KeyboardDismissal {
    @MainActor private static let handler = Handler()
    @MainActor private static weak var installedWindow: UIWindow?

    @MainActor
    static func install() {
        guard let window = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
            .flatMap(\.windows).first(where: \.isKeyWindow), installedWindow !== window else { return }
        let tap = UITapGestureRecognizer(target: handler, action: #selector(Handler.dismiss))
        tap.cancelsTouchesInView = false
        tap.delegate = handler
        window.addGestureRecognizer(tap)
        installedWindow = window
    }

    @MainActor
    private final class Handler: NSObject, UIGestureRecognizerDelegate {
        @objc func dismiss() {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            var view = touch.view
            while let current = view {
                if current is UITextField || current is UITextView { return false }
                // [ALTERADO] Não interfere em barra de abas, barra de navegação e barra de busca:
                // fechar o teclado no toque da aba "Buscar" brigava com a apresentação da busca.
                if current is UITabBar || current is UINavigationBar || current is UISearchBar { return false }
                let name = String(describing: type(of: current))
                if name.contains("TabBar") || name.contains("SearchBar") { return false }
                view = current.superview
            }
            return true
        }
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
    }
}
