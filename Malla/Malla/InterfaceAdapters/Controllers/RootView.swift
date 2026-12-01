//
//  RootView.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 30/11/26.
//

import SwiftUI

struct RootView: View {

    @Environment(Coordinator.self)
    private var coordinator

    var body: some View {

        @Bindable var navigation = coordinator

        TabView(selection: $navigation.currentTab) {

            // MARK: Viagens

            NavigationStack(
                path: $navigation.tripPath
            ) {

                coordinator.build(.tripHome)

                    .navigationDestination(
                        for: AppRouter.self
                    ) { route in

                        coordinator.build(route)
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

                coordinator.build(.luggageHome)

                    .navigationDestination(
                        for: AppRouter.self
                    ) { route in

                        coordinator.build(route)
                    }
            }
            .tabItem {
                Label(
                    "Bagagens",
                    systemImage: "suitcase.fill"
                )
            }
            .tag(TabModel.luggage)

            // MARK: Busca (futura)

            NavigationStack(
                path: $navigation.searchPath
            ) {

                PlaceholderView(
                    title: "Buscar",
                    description: "Implementar busca de itens e bagagens."
                )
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
    }
}
