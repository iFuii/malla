//
//  Coordinator.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 26/11/26.
//

import Observation
import SwiftUI

/// Manages tab-based navigation stacks and modal sheet presentation across the app.
///
/// `Coordinator` maintains an independent `NavigationPath` for each tab defined in ``TabModel``,
/// pushing ``AppRoute`` destinations and presenting ``AppSheetRoute`` modals without holding
/// view-specific state, launch state, or UIKit presentation code.
///
/// - Important: Isolated to `@MainActor` because it drives SwiftUI navigation state.
@Observable
@MainActor
final class Coordinator {

    // MARK: - Navigation paths

    /// The navigation stack for the Trips tab.
    var tripPath = NavigationPath()

    /// The navigation stack for the Luggages tab.
    var luggagePath = NavigationPath()

    /// The navigation stack for the Search tab.
    var searchPath = NavigationPath()

    /// The modal route currently presented as a sheet, or `nil` when no sheet is shown.
    var sheet: AppSheetRoute?

    /// Stays true until the dismissal animation ends, when the next alert can appear.
    var isSheetVisible = false

    /// The currently selected tab in the root `TabView`.
    var currentTab: TabModel = .trip

    /// The active `NavigationPath` corresponding to ``currentTab``.
    ///
    /// Reading or mutating this property forwards directly to ``tripPath``,
    /// ``luggagePath``, or ``searchPath`` depending on the selected tab.
    var path: NavigationPath {
        get {
            switch currentTab {
            case .trip:
                return tripPath
            case .luggage:
                return luggagePath
            case .search:
                return searchPath
            }
        }
        set {
            switch currentTab {
            case .trip:
                tripPath = newValue
            case .luggage:
                luggagePath = newValue
            case .search:
                searchPath = newValue
            }
        }
    }

    // MARK: - Navigation methods

    /// Appends a destination route onto the active tab's navigation stack.
    ///
    /// - Parameter route: The ``AppRoute`` destination to push.
    func push(_ route: AppRoute) {
        switch currentTab {
        case .trip:
            tripPath.append(route)
        case .luggage:
            luggagePath.append(route)
        case .search:
            searchPath.append(route)
        }
    }

    /// Removes the top element from the active tab's navigation stack.
    ///
    /// Does nothing when the active stack is already at its root.
    func pop() {
        switch currentTab {
        case .trip:
            if !tripPath.isEmpty {
                tripPath.removeLast()
            }
        case .luggage:
            if !luggagePath.isEmpty {
                luggagePath.removeLast()
            }
        case .search:
            if !searchPath.isEmpty {
                searchPath.removeLast()
            }
        }
    }

    /// Removes multiple elements from the active tab's navigation stack.
    ///
    /// - Parameter count: The number of destinations to remove. Values less than or equal to `0` are ignored.
    /// - Note: If `count` exceeds the current stack depth, the stack safely stops at its root.
    func pop(count: Int) {
        guard count > 0 else { return }
        for _ in 0..<count {
            pop()
        }
    }

    /// Resets the active tab's navigation stack back to its root screen.
    func popToRoot() {
        switch currentTab {
        case .trip:
            tripPath = NavigationPath()
        case .luggage:
            luggagePath = NavigationPath()
        case .search:
            searchPath = NavigationPath()
        }
    }

    // MARK: - Domain navigation flows

    /// Leaves the checklist celebration and opens the trip list, even when entered from Search.
    func returnToTripList() {
        if currentTab == .search {
            searchPath = NavigationPath()
        }
        currentTab = .trip
        tripPath = NavigationPath()
    }

    /// Replaces the planning screen with the details of the saved trip.
    ///
    /// - Parameter id: Identifier of the trip to display.
    func showTripDetails(_ id: UUID) {
        currentTab = .trip
        pop()
        push(.tripDetails(id))
    }

    /// Opens the trip details from a local notification, clearing the previous trip stack.
    ///
    /// - Parameter id: Unique identifier of the trip associated with the notification.
    func openTripFromNotification(_ id: UUID) {
        sheet = nil
        currentTab = .trip
        tripPath = NavigationPath()
        tripPath.append(AppRoute.tripDetails(id))
    }

    // MARK: - Sheets

    /// Presents a modal route as a sheet.
    ///
    /// - Parameter route: The ``AppSheetRoute`` destination to display.
    func presentSheet(_ route: AppSheetRoute) {
        sheet = route
    }

    /// Dismisses the currently presented sheet, if any.
    func dismissSheet() {
        sheet = nil
    }
}
