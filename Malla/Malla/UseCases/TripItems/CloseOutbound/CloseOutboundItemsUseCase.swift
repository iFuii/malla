//
//  CloseOutboundItemsUseCase.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 08/12/26.
//


import Foundation

/// Copies the outbound checklist into the return checklist.
///
/// This is the item half of the old `Trip.closeOutboundList()`. It exists only so the view
/// model does not talk to the repository directly: the copy is a single atomic write, guarded by
/// the repository, and the view model decides when to call it.
///
/// The copy is idempotent in the repository, so calling this twice does not duplicate items.
struct CloseOutboundItemsUseCase: CloseOutboundItemsInputBoundary {

    private let repository: any TripItemsRepository

    init(repository: any TripItemsRepository) {
        self.repository = repository
    }

    func execute(luggages: [UUID], tripID: UUID? = nil) async throws {
        guard !luggages.isEmpty else {
            throw ItemsUseCaseError.emptyLuggage
        }

        try await repository.closeOutbound(luggages: luggages, tripID: tripID)
    }
}
