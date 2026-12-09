//
//  AppLaunchState.swift
//  Malla
//

import Observation

/// Holds the app's launch presentation state independently from tab and stack navigation.
@MainActor
@Observable
final class AppLaunchState {

    /// Whether the splash screen is currently visible.
    private(set) var isShowingSplash = true

    /// Dismisses the splash screen so the main tab interface becomes visible.
    func finishSplash() {
        isShowingSplash = false
    }
}
