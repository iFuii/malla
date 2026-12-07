//
//  Coordinator.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 26/11/26.
//
import SwiftUI
import Observation
import UIKit

/// Maneges tab-based navigation stacks and modal sheet presentation across the app.
///
/// `Coordinator` maintains an independent `NavigationPath` for each tab defined in ``TabModel``.
/// Navigation actions such as ``push(_:)`` and  ``pop()`` automatically target the stack
///
///  - Important: Isolated to `@MainActor` because it drives SwiftUI  navigation state.

@Observable
@MainActor
final class Coordinator: CoordinatorProtocol {

    //MARK: - Navigation paths
    
    /// The navigation stack for Trip tab.
    var tripPath = NavigationPath()
    
    /// The navigation stack for Luggage tab.
    var luggagePath = NavigationPath()
    
    /// The navigation stack for Search tab.
    var searchPath = NavigationPath()

    var sheet: AppRouter?

    /// The current selected tab in the root `TabView`.
    var currentTab: TabModel = .trip

    /// The active `NavigationPath` corresponding to ``currentTab``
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

    //MARK: - Navigation Methods

    
    func push(_ route: AppRouter) {

        switch currentTab {

        case .trip:
            tripPath.append(route)

        case .luggage:
            luggagePath.append(route)

        case .search:
            searchPath.append(route)
        }
    }
    
    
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

    /// Removes multiples elements from the active tab's navigation stack
    ///
    /// - Parameter count: The number of views will be remove. Value less than or equal to `0` are ignored.
    /// - Note: If `count` exceeds the current stack depth, the stack safely stops at its root.
    func pop(count: Int) {

        guard count > 0 else { return }

        for _ in 0..<count {
            pop()
        }
    }
    
   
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

    //MARK: - Sheets

    
    func presentSheet(_ route: AppRouter) {
        sheet = route
    }
    
   
    func dismissSheet() {
        sheet = nil
    }
}
