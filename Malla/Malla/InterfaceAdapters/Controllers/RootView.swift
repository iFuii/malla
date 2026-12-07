//
//  RootView.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 30/11/26.
//

import SwiftUI

struct RootView<Destination: View>: View {

    @Environment(Coordinator.self)
    private var coordinator

    private let destination: (AppRouter) -> Destination

    init(@ViewBuilder destination: @escaping (AppRouter) -> Destination) {
        self.destination = destination
    }

    var body: some View {

        @Bindable var navigation = coordinator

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
        .sheet(item: $navigation.sheet) { route in
            destination(route)
        }
    }
}
