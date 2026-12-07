//
//  TabModel.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 29/11/26.
//

/// Represents the top-level tabs available in the app's root `TabView`.
///
/// Marked `nonisolated` and `Sendable` so tab values can be safely passed across concurrency boundaries.
nonisolated enum TabModel: Sendable {
    
    /// Displays the user's trips.
    case trip
    
    /// Displays the user's luggage list.
    case luggage
    
    /// Displays the search interface.
    case search
}
