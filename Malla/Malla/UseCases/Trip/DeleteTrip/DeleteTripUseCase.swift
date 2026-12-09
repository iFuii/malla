//
//  DeleteTripUseCase.swift
//  Malla
//
//  Created by Julio Sampaio on 03/12/26.
//

import Foundation

/// Deletes a persisted trip and cancels all local notifications associated with it.
struct DeleteTripUseCase: DeleteTripInputBoundary {
    private let repository: any TripRepository
    private let notificationScheduler: (any NotificationSchedulerProtocol)?
    
    /// Creates the delete trip use case.
    ///
    /// - Parameters:
    ///   - repository: Trip persistence boundary.
    ///   - notificationScheduler: Optional notification scheduler for cancelling trip alerts.
    init(
        repository: any TripRepository,
        notificationScheduler: (any NotificationSchedulerProtocol)? = nil
    ) {
        self.repository = repository
        self.notificationScheduler = notificationScheduler
    }
    
    /// Deletes the trip matching `tripID` and cancels both reminder-level and trip-level alerts.
    ///
    /// - Parameter tripID: Unique identifier of the trip to delete.
    func deleteTrip(tripID: UUID) async throws {
        let existingTrip = try? await repository.get().first(where: { $0.id == tripID })
        try await repository.delete(tripID: tripID)

        if let existingTrip, !existingTrip.reminders.isEmpty {
            await notificationScheduler?.cancelNotifications(for: existingTrip.reminders.map(\.id))
        }
        await notificationScheduler?.cancelAllNotifications(for: tripID)
    }
}
