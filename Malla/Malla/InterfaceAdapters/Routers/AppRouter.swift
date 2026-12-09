//
//  AppRouter.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 26/11/26.
//
//

import Foundation

/// Represents all navigable destinations and modal routes in the app.
///
/// Conforms to `Identifiable` so routes can be passed directly to SwiftUI's `.sheet(item:)` modifier.
enum AppRouter: Hashable, Identifiable {
    
    /// The root screen of the Trips tab.
    case tripHome
    
    /// The root screen of the Luggages tab.
    case luggageHome
    
    // MARK: - Trips
    
    /// The flow for creating a new trip.
    case createTrip
    
    /// The flow for editing an existing trip.
    case editTrip(UUID)
    
    /// The detail screen for a specific trip.
    ///
    /// - Parameter id: The unique identifier of the trip to display.
    case tripDetails(UUID)
    
    /// The confirmation screen shown after closing the outbound list.
    case packingDone
    
    /// The root screen of the Search tab.
    case search
    
    // MARK: - Baggages
    
    /// The detail screen for a specific luggage item.
    ///
    /// - Parameter id: The unique identifier of the luggage to display.
    case bagDetails(UUID)
    
    /// The luggage creation flow, presented as a sheet.
    case createBag

    /// The detail/edit screen for a luggage associated with a specific trip.
    ///
    /// - Parameter id: The unique identifier of the trip luggage to display.
    case tripLuggageDetails(UUID)

    /// The creation flow for a luggage associated with a specific trip, presented as a sheet.
    ///
    /// - Parameter tripID: The unique identifier of the trip that owns the luggage.
    case createTripLuggage(UUID)

    /// The items list screen for a specific luggage.
    ///
    /// - Parameter luggageID: The unique identifier of the luggage whose items are managed.
    case tripItems(UUID)
    
    /// A stable string representation of the route used to satisfy `Identifiable`.
    var id: String {
        String(describing: self)
    }
}
