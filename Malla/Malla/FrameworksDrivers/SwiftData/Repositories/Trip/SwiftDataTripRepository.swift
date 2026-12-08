//
//  SwiftDataTripRepository.swift
//  Malla
//
//  Created by Julio Sampaio on 03/12/26.
//

import Foundation
import SwiftData

/// [ALTERADO] Base do Júlio (mesmos 4 métodos do protocolo `TripRepository`).
/// O que mudou e por quê:
/// - CORREÇÃO (id): `get()` e `update()` criavam `Trip(...)` sem passar o `id` do model. Como o
///   `init` antigo gerava um UUID novo, a entidade devolvida nunca batia com o registro salvo.
///   Agora o id do model é repassado (`makeEntity(from:)`).
/// - O mapeamento model ⇄ entidade foi centralizado em 3 funções privadas (`makeModel`, `apply`,
///   `makeEntity`) para `create` e `update` não duplicarem 10 linhas cada.
/// - `create`/`update` agora também persistem lembretes, bagagens (`luggageIDs`), checklist de
///   ida/volta e `isReturnCompleted` — necessários para o fluxo Planejar Viagem → Checklist.
/// - `update` devolve a entidade recebida (antes devolvia uma cópia com id novo).
@ModelActor
actor SwiftDataTripRepository: TripRepository {

    // MARK: TripRepository

    func create(_ trip: Trip) async throws {
        let model = makeModel(from: trip)
        modelContext.insert(model)
        try modelContext.save()
    }

    func delete(tripID: UUID) async throws {
        let tripID = tripID
        let descriptor = FetchDescriptor<TripModel>(
            predicate: #Predicate { $0.id == tripID }
        )

        guard let tripModel = try modelContext.fetch(descriptor).first else {
            throw TripError.notFound
        }

        modelContext.delete(tripModel)
        try modelContext.save()
    }

    func update(_ trip: Trip) async throws -> Trip {
        let targetID = trip.id
        let descriptor = FetchDescriptor<TripModel>(
            predicate: #Predicate { $0.id == targetID }
        )

        guard let tripModel = try modelContext.fetch(descriptor).first else {
            throw TripError.notFound
        }

        apply(trip, to: tripModel)
        synchronizeReminders(trip.reminders, for: tripModel)
        try modelContext.save()

        return trip
    }

    func get() async throws -> [Trip] {
        let descriptor = FetchDescriptor<TripModel>(
            sortBy: [SortDescriptor(\.date, order: .forward)]
        )

        return try modelContext.fetch(descriptor).map(makeEntity(from:))
    }

    // MARK: Mapeamento model ⇄ entidade

    private func makeModel(from trip: Trip) -> TripModel {
        let model = TripModel(
            id: trip.id,
            name: trip.name,
            date: trip.date,
            UFPicture: trip.ufPicture,
            type: trip.type,
            luggage: trip.luggageIDs,
            duration: trip.duration,
            recurrence: trip.recurrence,
            ufOrigin: trip.ufOrigin,
            ufDestination: trip.ufDestination,
            origin: trip.origin,
            destination: trip.destination,
            checklistData: try? JSONEncoder().encode(trip.items),
            returnChecklistData: trip.returnItems.flatMap { try? JSONEncoder().encode($0) },
            isReturnCompleted: trip.isReturnCompleted,
            isRoundTrip: trip.isRoundTrip
        )
        model.reminders = trip.reminders.map { makeReminderModel(from: $0, trip: model) }
        return model
    }

    private func apply(_ trip: Trip, to model: TripModel) {
        model.name = trip.name
        model.date = trip.date
        model.UFPicture = trip.ufPicture
        model.type = trip.type
        model.duration = trip.duration
        model.recurrence = trip.recurrence
        model.ufOrigin = trip.ufOrigin
        model.ufDestination = trip.ufDestination
        model.origin = trip.origin
        model.destination = trip.destination
        model.luggage = trip.luggageIDs
        model.checklistData = try? JSONEncoder().encode(trip.items)
        model.returnChecklistData = trip.returnItems.flatMap { try? JSONEncoder().encode($0) }
        model.isReturnCompleted = trip.isReturnCompleted
        model.isRoundTrip = trip.isRoundTrip
    }

    private func makeEntity(from model: TripModel) -> Trip {
        Trip(
            id: model.id,
            name: model.name,
            date: model.date,
            ufPicture: model.UFPicture,
            type: model.type,
            duration: model.duration,
            recurrence: model.recurrence,
            ufOrigin: model.ufOrigin,
            ufDestination: model.ufDestination,
            origin: model.origin,
            destination: model.destination,
            luggageIDs: model.luggage ?? [],
            reminders: (model.reminders ?? []).map { reminder in
                Reminder(
                    id: reminder.id,
                    date: reminder.date,
                    time: reminder.time,
                    title: reminder.title,
                    reminderDescription: reminder.reminderDescription ?? "",
                    tripID: model.id,
                    offset: reminder.offsetRawValue.flatMap(TripReminderOffset.init(rawValue:))
                )
            },
            items: model.checklistData.flatMap {
                try? JSONDecoder().decode([ChecklistItem].self, from: $0)
            } ?? [],
            returnItems: model.returnChecklistData.flatMap {
                try? JSONDecoder().decode([ChecklistItem].self, from: $0)
            },
            isReturnCompleted: model.isReturnCompleted ?? false,
            isRoundTrip: model.isRoundTrip ?? true
        )
    }

    // MARK: Lembretes

    /// Deixa os lembretes do model iguais aos da entidade: remove os que saíram, atualiza os que
    /// continuam e cria os novos.
    private func synchronizeReminders(_ reminders: [Reminder], for trip: TripModel) {
        let requestedIDs = Set(reminders.map(\.id))
        let current = trip.reminders ?? []

        for model in current where !requestedIDs.contains(model.id) {
            modelContext.delete(model)
        }

        var byID = Dictionary(uniqueKeysWithValues: current.map { ($0.id, $0) })
        trip.reminders = reminders.map { reminder in
            if let model = byID.removeValue(forKey: reminder.id) {
                model.date = reminder.date
                model.time = reminder.time
                model.title = reminder.title
                model.reminderDescription = reminder.reminderDescription
                model.offsetRawValue = reminder.offset?.rawValue
                return model
            }
            return makeReminderModel(from: reminder, trip: trip)
        }
    }

    private func makeReminderModel(from reminder: Reminder, trip: TripModel) -> ReminderModel {
        ReminderModel(
            id: reminder.id,
            date: reminder.date,
            time: reminder.time,
            title: reminder.title,
            reminderDescription: reminder.reminderDescription,
            trip: trip,
            offsetRawValue: reminder.offset?.rawValue
        )
    }
}
