//
//  RootView.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 30/11/26.
//

import SwiftUI

/// The app's root container hosting the splash transition, the three-tab `TabView`
/// (trips, luggage, search), per-tab `NavigationStack`s, and modal sheet presentation.
///
/// `RootView` renders destinations supplied by the composition root (``AppViewFactory``) and
/// reads launch state from ``AppLaunchState`` and navigation state from ``Coordinator``.
struct RootView<RootContent: View, Destination: View, SheetContent: View>: View {

    @Environment(Coordinator.self)
    private var coordinator

    private let launchState: AppLaunchState
    private let rootContent: (TabModel) -> RootContent
    private let destination: (AppRoute) -> Destination
    private let sheetContent: (AppSheetRoute) -> SheetContent

    /// Creates the root container view.
    ///
    /// - Parameters:
    ///   - launchState: Launch lifecycle state controlling splash visibility.
    ///   - rootContent: Builder for each tab's root view.
    ///   - destination: Builder for stack-pushed ``AppRoute`` destinations.
    ///   - sheetContent: Builder for modally presented ``AppSheetRoute`` destinations.
    init(
        launchState: AppLaunchState,
        @ViewBuilder rootContent: @escaping (TabModel) -> RootContent,
        @ViewBuilder destination: @escaping (AppRoute) -> Destination,
        @ViewBuilder sheetContent: @escaping (AppSheetRoute) -> SheetContent
    ) {
        self.launchState = launchState
        self.rootContent = rootContent
        self.destination = destination
        self.sheetContent = sheetContent
    }

    var body: some View {
        @Bindable var navigation = coordinator

        ZStack {
            if launchState.isShowingSplash {
                SplashView {
                    launchState.finishSplash()
                }
                .transition(.opacity)
            } else {
                TabView(selection: $navigation.currentTab) {
                    NavigationStack(path: $navigation.tripPath) {
                        rootContent(.trip)
                            .navigationDestination(for: AppRoute.self) { route in
                                destination(route)
                            }
                    }
                    .tabItem {
                        Label("Viagens", systemImage: "airplane")
                    }
                    .tag(TabModel.trip)

                    NavigationStack(path: $navigation.luggagePath) {
                        rootContent(.luggage)
                            .navigationDestination(for: AppRoute.self) { route in
                                destination(route)
                            }
                    }
                    .tabItem {
                        Label("Bagagens", systemImage: "suitcase.fill")
                    }
                    .tag(TabModel.luggage)

                    NavigationStack(path: $navigation.searchPath) {
                        rootContent(.search)
                            .navigationDestination(for: AppRoute.self) { route in
                                destination(route)
                            }
                    }
                    .tabItem {
                        Label("Buscar", systemImage: "magnifyingglass")
                    }
                    .tag(TabModel.search)
                }
                .tint(.primary)
                .sheet(item: $navigation.sheet, onDismiss: { navigation.isSheetVisible = false }) { route in
                    NavigationStack { sheetContent(route) }
                        .onAppear { navigation.isSheetVisible = true }
                        .presentationDetents([.large])
                        .presentationDragIndicator(.visible)
                }
                .onAppear {
                    DispatchQueue.main.async { KeyboardDismissal.install() }
                }
            }
        }
        .animation(.easeInOut(duration: 0.4), value: launchState.isShowingSplash)
    }
}
