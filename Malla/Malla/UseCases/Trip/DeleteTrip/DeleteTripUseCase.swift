//
//  DeleteTripUseCase.swift
//  Malla
//
//  Created by Julio Sampaio on 03/12/26.
//

import Foundation

struct DeleteTripUseCase: DeleteTripInputBoundary {
    private let repository: any TripRepository
    private let notificationScheduler: (any NotificationSchedulerProtocol)?
    
    init(
        repository: any TripRepository,
        notificationScheduler: (any NotificationSchedulerProtocol)? = nil
    ) {
        self.repository = repository
        self.notificationScheduler = notificationScheduler
    }
    
    func deleteTrip(tripID: UUID) async throws {
        let existingTrip = try? await repository.get().first(where: { $0.id == tripID })
        try await repository.delete(tripID: tripID)

        if let existingTrip, !existingTrip.reminders.isEmpty {
            await notificationScheduler?.cancelNotifications(for: existingTrip.reminders.map(\.id))
        }
        await notificationScheduler?.cancelAllNotifications(for: tripID)
    }
}
