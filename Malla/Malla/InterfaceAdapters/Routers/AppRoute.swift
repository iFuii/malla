//
//  AppRoute.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 26/11/26.
//

import Foundation

/// Represents stack-based navigation destinations pushed onto a tab's `NavigationStack`.
///
/// Tab roots use ``TabModel`` and modal sheets use ``AppSheetRoute``.
enum AppRoute: Hashable {

    // MARK: - Trips

    /// The flow for creating a new trip.
    case createTrip

    /// The flow for editing an existing trip.
    ///
    /// - Parameter id: The unique identifier of the trip to edit.
    case editTrip(UUID)

    /// The trip detail screen containing the checklist and trip information.
    ///
    /// - Parameter id: The unique identifier of the trip to display.
    case tripDetails(UUID)

    /// Celebrates a saved checklist while the trip remains active.
    case packingDone

    // MARK: - Luggages

    /// The detail/edit screen for a registered luggage.
    ///
    /// - Parameter id: The unique identifier of the luggage to display.
    case bagDetails(UUID)

    /// The detail/edit screen for a luggage associated with a specific trip.
    ///
    /// - Parameter id: The unique identifier of the trip luggage to display.
    case tripLuggageDetails(UUID)

    /// The items management screen for a specific luggage.
    ///
    /// - Parameter luggageID: The unique identifier of the luggage whose items are managed.
    case tripItems(UUID)
}
