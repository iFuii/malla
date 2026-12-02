//
//  MallaApp.swift
//  Malla
//
//  Created by Julio Sampaio on 24/11/26.
//

import SwiftUI
import SwiftData

@main
struct MallaApp: App {

    @State private var coordinator = Coordinator()

    private let viewFactory = AppViewFactory(dependencies: .live)

    var sharedModelContainer: ModelContainer = {

        let schema = Schema([
            Item.self
        ])

        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false
        )

        do {
            return try ModelContainer(
                for: schema,
                configurations: [configuration]
            )
        } catch {
            fatalError(
                "Could not create ModelContainer: \(error)"
            )
        }
    }()

    var body: some Scene {

        WindowGroup {

            RootView { route in
                viewFactory.makeView(for: route)
            }
            .environment(coordinator)
        }
        .modelContainer(sharedModelContainer)
    }
}
