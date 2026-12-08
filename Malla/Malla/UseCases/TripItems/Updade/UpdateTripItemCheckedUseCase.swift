//
//  UpdateTripItemCheckedUseCase.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 08/12/26.
//

import Foundation

/// Checks or unchecks an item in the checklist.
///
/// This is the operation the checklist was missing. Before the SwiftData migration, checking
/// an item was a JSON mutation inside `TripModel`, saved with the whole trip through
/// `UpdateTripInputBoundary`. Now each tap writes a single row, so the checklist does not rewrite
/// the trip on every check.
struct UpdateTripItemCheckedUseCase: UpdateTripItemCheckedInputBoundary {

    private let repository: any TripItemsRepository

    init(repository: any TripItemsRepository) {
        self.repository = repository
    }

    func execute(id: UUID, isChecked: Bool) async throws {
        try await repository.updateChecked(id: id, isChecked: isChecked)
    }
}
