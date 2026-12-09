//
//  DeleteTripInputBoundary.swift
//  Malla
//
//  Created by Julio Sampaio on 03/12/26.
//

import Foundation

/// Input boundary for deleting a trip and cancelling its scheduled notifications.
protocol DeleteTripInputBoundary: Sendable {
    /// Deletes the trip identified by `tripID` and cancels any linked notifications.
    ///
    /// - Parameter tripID: Unique identifier of the trip to remove.
    func deleteTrip(tripID: UUID) async throws
}
