//
//  UpdateTripUseCase.swift
//  Malla
//
//  [NOVO] O repositório do Júlio já tinha `update(_:)`, mas não existia caso de uso para chamá-lo
//  (a camada de apresentação não pode falar direto com o repositório). Este use case é usado
//  tanto na edição da viagem quanto a cada marcação/edição do checklist.
//
//  Diferente do `CreateTripUseCase`, não bloqueia datas passadas: editar uma viagem em andamento
//  (ou marcar a mala de volta) é legítimo.
//

import Foundation

/// Validates trip updates, persists changes, and resynchronizes local reminder notifications.
struct UpdateTripUseCase: UpdateTripInputBoundary {
    private let repository: any TripRepository
    private let notificationScheduler: (any NotificationSchedulerProtocol)?

    /// Creates the update-trip use case.
    ///
    /// - Parameters:
    ///   - repository: Trip persistence boundary.
    ///   - notificationScheduler: Optional scheduler used to cancel/reschedule reminder alerts.
    init(
        repository: any TripRepository,
        notificationScheduler: (any NotificationSchedulerProtocol)? = nil
    ) {
        self.repository = repository
        self.notificationScheduler = notificationScheduler
    }

    /// Validates `trip`, updates it in storage, and synchronizes pending notifications.
    ///
    /// - Parameters:
    ///   - trip: Updated trip entity.
    ///   - reconcilingChecklist: Reconcile catalog items in the same transaction as the trip.
    /// - Returns: The persisted ``Trip`` entity.
    /// - Throws: ``TripError/emptyName`` when the trimmed trip name is empty.
    func updateTrip(_ trip: Trip, reconcilingChecklist: Bool = false,
                    checklistEdits: ChecklistEdits? = nil) async throws -> Trip {
        let name = trip.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { throw TripError.emptyName }

        if let checklistEdits {
            guard checklistEdits.tripID == trip.id, checklistEdits.luggageIDs == trip.luggageIDs else {
                throw TripError.invalidData
            }
            try checklistEdits.validate()
        }

        var entity = trip
        entity.name = name

        let previousTrip = try? await repository.get().first(where: { $0.id == entity.id })
        let updatedTrip = try await repository.update(
            entity, reconcilingChecklist: reconcilingChecklist, checklistEdits: checklistEdits
        )
        await syncNotifications(previousTrip: previousTrip, updatedTrip: updatedTrip)
        return updatedTrip
    }

    private func syncNotifications(previousTrip: Trip?, updatedTrip: Trip) async {
        guard let notificationScheduler else { return }

        let oldIDs = Set(previousTrip?.reminders.map(\.id) ?? [])
        let activeReminders = updatedTrip.activeReminders
        let activeIDs = Set(activeReminders.map(\.id))
        let disabledIDs = updatedTrip.reminders.filter { $0.offset == TripReminderOffset.none }.map(\.id)
        let idsToCancel = Array(oldIDs.subtracting(activeIDs).union(disabledIDs))

        if !idsToCancel.isEmpty {
            await notificationScheduler.cancelNotifications(for: idsToCancel)
        }

        let shouldReschedule = previousTrip == nil
            || previousTrip?.activeReminders != activeReminders
            || previousTrip?.destination != updatedTrip.destination

        guard shouldReschedule, !activeReminders.isEmpty else { return }

        let granted = await notificationScheduler.requestAuthorizationIfNeeded()
        if granted {
            await notificationScheduler.scheduleNotifications(
                for: activeReminders,
                tripDestination: updatedTrip.destination
            )
        }
    }
}
