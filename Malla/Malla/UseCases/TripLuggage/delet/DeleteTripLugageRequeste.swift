//
//  DeleteTripLugageRequeste.swift
//  Malla
//

import Foundation

/// Request payload carrying the identifiers of trip luggages to delete.
struct DeleteTripLugageRequeste: Sendable {
    /// Identifiers of the trip luggages that should be removed.
    var ids: [UUID]

    /// Creates a delete request for the given trip luggage identifiers.
    ///
    /// - Parameter ids: Identifiers of the trip luggages to delete.
    init(ids: [UUID]) {
        self.ids = ids
    }
}
