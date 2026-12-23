//
//  UpdateTripInputBoundary.swift
//  Malla
//
//  [NOVO] Porta de entrada do caso de uso "salvar alterações da viagem". Segue o mesmo padrão
//  dos boundaries do Júlio (`CreateTripInputBoundary`, `DeleteTripInputBoundary`): o ViewModel
//  depende deste protocolo, nunca da struct concreta.
//

import Foundation

/// Input boundary for updating an existing trip and synchronizing its reminder notifications.
protocol UpdateTripInputBoundary: Sendable {
    /// Validates and persists changes to `trip`.
    ///
    /// - Parameters:
    ///   - trip: Updated trip entity.
    ///   - reconcilingChecklist: Set by the planner when duration, type or bag order changes.
    ///   - checklistEdits: Pending manual changes to commit with the trip.
    /// - Returns: The persisted ``Trip`` entity.
    @discardableResult
    func updateTrip(_ trip: Trip, reconcilingChecklist: Bool, checklistEdits: ChecklistEdits?) async throws -> Trip
}

extension UpdateTripInputBoundary {
    /// Checklist actions persist only the trip fields they edited.
    @discardableResult
    func updateTrip(_ trip: Trip) async throws -> Trip {
        try await updateTrip(trip, reconcilingChecklist: false, checklistEdits: nil)
    }
}
