//
//  CoordinatorProtocol.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 26/11/26.
//
//

import SwiftUI

/// Defines the navigation contract for managing stack-based routes and modal sheets.
protocol CoordinatorProtocol{
    
    /// The active navigation stack for the currently selected tab.
    var path: NavigationPath { get set }
    
    /// The route currently presented as a modal sheet, or `nil` when no sheet is shown.
    var sheet: AppRouter? { get set }
    
    /// Appends a destination route onto the active tab's navigation stack.
    ///
    /// - Parameter route: The ``AppRouter`` destination to push.
    func push(_ route: AppRouter)
    
    /// Removes the last element in active tab's navigation stack
    ///
    /// If the stack is empty this function does nothing
    func pop()
    
    /// Resets the active tab's navigation stack back to its root view.
    ///
    /// Stacks belonging to other tabs remain untouched.
    func popToRoot()
    
    /// Presents a route modally as a sheet.
    ///
    /// - Parameter route: The ``AppRouter`` destination to display.
    func presentSheet(_ route: AppRouter)
    
    /// Dismisses the currently presented sheet, if any.
    func dismissSheet()
}
