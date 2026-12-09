//
//  UpdateTripInputBoundary.swift
//  Malla
//
//  [NOVO] Porta de entrada do caso de uso "salvar alterações da viagem". Segue o mesmo padrão
//  dos boundaries do Júlio (`CreateTripInputBoundary`, `DeleteTripInputBoundary`): o ViewModel
//  depende deste protocolo, nunca da struct concreta.
//

import Foundation

protocol UpdateTripInputBoundary: Sendable {
    @discardableResult
    func updateTrip(_ trip: Trip) async throws -> Trip
}
