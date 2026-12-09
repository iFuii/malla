//
//  AppSheetRoute.swift
//  Malla
//

import Foundation

/// Represents modal destinations presented as sheets across the app.
///
/// Kept separate from ``AppRoute`` so push-only routes and tab roots cannot be presented as
/// sheets at compile time.
enum AppSheetRoute: Hashable, Identifiable {

    /// The luggage creation flow presented as a sheet.
    case createBag

    /// The creation flow for a luggage associated with a specific trip, presented as a sheet.
    ///
    /// - Parameter tripID: The unique identifier of the trip that owns the luggage.
    case createTripLuggage(UUID)

    /// A stable identifier used by SwiftUI's `.sheet(item:)` modifier.
    var id: String {
        switch self {
        case .createBag:
            return "createBag"
        case .createTripLuggage(let tripID):
            return "createTripLuggage-\(tripID.uuidString)"
        }
    }
}
