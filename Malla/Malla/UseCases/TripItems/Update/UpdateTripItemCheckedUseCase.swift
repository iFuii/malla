//
//  UpdateTripItemCheckedUseCase.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 08/12/26.
//

import Foundation

/// Updates a single checkmark or resets the checklist. The repository clears
/// manual completion in the same save as the changed checkmarks.
struct UpdateTripItemCheckedUseCase: UpdateTripItemCheckedInputBoundary {

    private let repository: any TripItemsRepository

    init(repository: any TripItemsRepository) {
        self.repository = repository
    }

    func resetChecklist(tripID: UUID) async throws {
        try await repository.resetChecklist(tripID: tripID)
    }

    func execute(id: UUID, isChecked: Bool) async throws {
        try await repository.updateChecked(id: id, isChecked: isChecked)
    }
}
