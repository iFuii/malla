//
//  RootView.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 30/11/26.
//

import SwiftUI

// [ALTERADO] Base do Felipe com: splash inicial, aba Buscar real (antes placeholder), busca
// (`searchable`) ligada ao `Coordinator`, sheet de criação de bagagem e fechar teclado ao tocar fora.
struct RootView<Destination: View>: View {

    @Environment(Coordinator.self)
    private var coordinator

    private let destination: (AppRouter) -> Destination

    init(@ViewBuilder destination: @escaping (AppRouter) -> Destination) {
        self.destination = destination
    }

    var body: some View {

        @Bindable var navigation = coordinator

        ZStack {
            if coordinator.isShowingSplash {
                SplashView().transition(.opacity)
            } else {
                TabView(selection: $navigation.currentTab) {

                    // MARK: Viagens

            NavigationStack(
                path: $navigation.tripPath
            ) {

                destination(.tripHome)

                    .navigationDestination(
                        for: AppRouter.self
                    ) { route in

                        destination(route)
                    }
            }
            .tabItem {
                Label(
                    "Viagens",
                    systemImage: "airplane"
                )
            }
            .tag(TabModel.trip)

                    // MARK: Bagagens

            NavigationStack(
                path: $navigation.luggagePath
            ) {

                destination(.luggageHome)

                    .navigationDestination(
                        for: AppRouter.self
                    ) { route in

                        destination(route)
                    }
            }
            .tabItem {
                Label(
                    "Bagagens",
                    systemImage: "suitcase.fill"
                )
            }
            .tag(TabModel.luggage)

                    // MARK: Busca

            NavigationStack(
                path: $navigation.searchPath
            ) {

                destination(.search)
                    // [ALTERADO] A busca agora é da aba Buscar (antes estava no TabView inteiro).
                    // Ligada ao TabView, a barra de busca era recriada a cada troca de aba e,
                    // junto do `isSearchPresented` forçado, causava loop de layout e a tela
                    // travada/distorcida.
                    .searchable(text: $navigation.searchText,
                                isPresented: $navigation.isSearchPresented,
                                prompt: "Viagens e bagagens")
            }
            .tabItem {
                Label(
                    "Buscar",
                    systemImage: "magnifyingglass"
                )
            }
            .tag(TabModel.search)
                }
                .tint(.primary)
                .sheet(item: $navigation.sheet) { route in
                    NavigationStack { destination(route) }
                        .presentationDetents([.large])
                        .presentationDragIndicator(.visible)
                }
                .onAppear {
                    DispatchQueue.main.async { KeyboardDismissal.install() }
                }
            }
        }
        .animation(.easeInOut(duration: 0.4), value: coordinator.isShowingSplash)
        .task {
            try? await Task.sleep(for: .seconds(3))
            coordinator.finishSplash()
        }
    }
}
