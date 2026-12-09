//
//  HostedView.swift
//  MallaTests
//
//  Puts a SwiftUI view in a real window of the test host app, so `.task`, `.onAppear`
//  and `.onChange` run. No third-party library is needed.
//

import SwiftUI
import Testing
import UIKit
@testable import Malla

/// Hosts a SwiftUI view inside an active `UIWindow` so lifecycle modifiers execute during tests.
@MainActor
final class HostedView {
    private var window: UIWindow?

    init(_ view: some View, coordinator: Coordinator? = nil) throws {
        let coordinator = coordinator ?? Coordinator()
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        )
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 390, height: 844)
        window.rootViewController = UIHostingController(
            rootView: NavigationStack { view }.environment(coordinator)
        )
        window.isHidden = false
        window.layoutIfNeeded()
        self.window = window
    }


    func close() {
        window?.isHidden = true
        window?.rootViewController = nil
        window = nil
    }

    /// Gives SwiftUI time to process a state change before the next one.
    static func settle() async throws {
        try await Task.sleep(for: .milliseconds(150))
    }
}
