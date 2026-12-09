//
//  MallaApp.swift
//  Malla
//
//  Created by Julio Sampaio on 24/11/26.
//

import SwiftUI
import SwiftData
import TipKit

/// [ALTERADO] Mudanças em relação ao original (Júlio/Felipe):
/// - O `Schema` só tinha `Item.self`, então o SwiftData NÃO criava as tabelas de viagem,
///   bagagem, lembrete e itens e qualquer `insert` dos repositórios falhava. Agora registra todos
///   os `@Model` do projeto.
/// - O `ModelContainer` é criado no `init` para ser compartilhado com os repositórios
///   (`AppDependencies.live(modelContainer:)`) — antes o container e a factory eram independentes.
/// - `Tips.configure` inicializa o TipKit (dicas do design).
@main
struct MallaApp: App {

    @State private var coordinator: Coordinator
    @State private var launchState: AppLaunchState

    private let viewFactory: AppViewFactory
    private let sharedModelContainer: ModelContainer
    private let notificationDelegate: LocalNotificationDelegate

    init() {
        let coordinator = Coordinator()
        let launchState = AppLaunchState()
        _coordinator = State(initialValue: coordinator)
        _launchState = State(initialValue: launchState)

        let notificationDelegate = LocalNotificationDelegate { tripID in
            launchState.finishSplash()
            coordinator.openTripFromNotification(tripID)
        }
        notificationDelegate.register()
        self.notificationDelegate = notificationDelegate

        let schema = Schema([
            TripModel.self,
            TripItemModel.self,
            TripLuggageModel.self,
            LuggageModel.self,
            ReminderModel.self
        ])

        do {
            let container = try ModelContainer(
                for: schema,
                configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)]
            )
            sharedModelContainer = container
            viewFactory = AppViewFactory(dependencies: .live(modelContainer: container))
        } catch {
            fatalError("Não foi possível iniciar o banco de dados: \(error)")
        }

        try? Tips.configure([.displayFrequency(.immediate)])
    }

    var body: some Scene {
        WindowGroup {
            RootView(
                launchState: launchState,
                rootContent: { tab in
                    viewFactory.makeRootView(for: tab)
                },
                destination: { route in
                    viewFactory.makeView(for: route)
                },
                sheetContent: { sheet in
                    viewFactory.makeSheetView(for: sheet)
                }
            )
            .environment(coordinator)
        }
        .modelContainer(sharedModelContainer)
    }
}
