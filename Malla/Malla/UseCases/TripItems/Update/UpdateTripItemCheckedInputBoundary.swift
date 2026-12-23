//
//  UpdateTripItemCheckedInputBoundary.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 08/12/26.
//

import Foundation

/// Input boundary for checking and unchecking an item in the checklist.
///
/// The caller passes the target state instead of asking for a toggle, so the decision stays in the
/// view model — which already holds the current value and can undo it if the write fails.
protocol UpdateTripItemCheckedInputBoundary: Sendable {

    /// Checks or unchecks the item.
    ///
    /// - Parameters:
    ///   - id: The identifier of the item.
    ///   - isChecked: The new state.
    /// - Throws: ``ItemsUseCaseError/notFound`` when the item does not exist.
    func execute(id: UUID, isChecked: Bool) async throws

    /// Reopens the checklist across all bags without removing or regenerating items.
    func resetChecklist(tripID: UUID) async throws
}
