//
//  CreateTripUseCase.swift
//  Malla
//
//  Created by Julio Sampaio on 03/12/26.
//

import Foundation

/// [ALTERADO] Base do Júlio (mesmo init, mesmo protocolo `CreateTripInputBoundary`).
/// Correções feitas:
/// 1. A validação de data comparava `combine(date:)` (que zera a hora → meia-noite de hoje) com
///    `Date.now`; assim, uma viagem que começa HOJE sempre caía em `dateNotAllowed`.
///    Agora compara com o início do dia de hoje.
/// 2. O use case recriava a viagem com `Trip(...)` campo a campo, o que (a) gerava um id novo —
///    a tela navegava para um id que não existia no banco — e (b) descartava os campos novos
///    (bagagens, lembretes, checklist). Agora a entidade recebida é gravada com o nome já "trimado".
/// 3. Removido o `let savedTrip = ...` que nunca era usado (warning).
/// `reminderRepository` foi mantido no init (contrato do Júlio): lembretes avulsos continuam
/// possíveis via `ReminderRepository`; os lembretes do formulário viajam dentro de `Trip` e são
/// gravados no mesmo `save()` da viagem (uma única transação).
final class CreateTripUseCase: CreateTripInputBoundary, Sendable {
    
    private let reminderRepository: any ReminderRepository
    private let tripRepository: any TripRepository
    private let notificationScheduler: (any NotificationSchedulerProtocol)?
    
    init(
        reminderRepository: any ReminderRepository,
        tripRepository: any TripRepository,
        notificationScheduler: (any NotificationSchedulerProtocol)? = nil
    ) {
        self.reminderRepository = reminderRepository
        self.tripRepository = tripRepository
        self.notificationScheduler = notificationScheduler
    }
    
    private func combine(date: Date) -> Date {
        let calendar = Calendar.current
        let dateComponents = calendar.dateComponents([.year, .month, .day], from: date)
        
        var combined = DateComponents()
        combined.year = dateComponents.year
        combined.month = dateComponents.month
        combined.day = dateComponents.day
        
        return calendar.date(from: combined) ?? date
    }
    
    func createTrip(_ trip: Trip) async throws {
        let trimmedTitle = trip.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            throw TripError.emptyName
        }
        
        // [CORREÇÃO] compara dia com dia (hoje é permitido).
        let scheduledDate = combine(date: trip.date)
        guard scheduledDate >= Calendar.current.startOfDay(for: Date.now) else {
            throw TripError.dateNotAllowed
        }
        
        // [CORREÇÃO] preserva id + campos novos; só normaliza o nome.
        var tripEntity = trip
        tripEntity.name = trimmedTitle
        
        try await tripRepository.create(tripEntity)

        let activeReminders = tripEntity.reminders.filter { $0.offset != TripReminderOffset.none }
        if !activeReminders.isEmpty, let notificationScheduler {
            let granted = await notificationScheduler.requestAuthorizationIfNeeded()
            if granted {
                await notificationScheduler.scheduleNotifications(
                    for: activeReminders,
                    tripDestination: tripEntity.destination
                )
            }
        }
    }
}
