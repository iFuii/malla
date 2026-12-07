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

struct UpdateTripUseCase: UpdateTripInputBoundary {
    private let repository: any TripRepository

    init(repository: any TripRepository) {
        self.repository = repository
    }

    func updateTrip(_ trip: Trip) async throws -> Trip {
        let name = trip.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { throw TripError.emptyName }

        var entity = trip
        entity.name = name
        return try await repository.update(entity)
    }
}
