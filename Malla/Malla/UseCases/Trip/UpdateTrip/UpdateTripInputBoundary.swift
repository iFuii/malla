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
    /// - Parameter trip: Updated trip entity.
    /// - Returns: The persisted ``Trip`` entity.
    @discardableResult
    func updateTrip(_ trip: Trip) async throws -> Trip
}
