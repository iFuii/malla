//
//  TripItemListViewModelTests.swift
//  MallaTests
//

import Foundation
import Testing
@testable import Malla

@MainActor
struct TripItemListViewModelTests {

    @Test("It should keep the luggage and the delete use case it receives")
    func keepsDependencies() async throws {
        let spy = SpyDeleteTripItemUseCase()
        let luggage = Fixture.luggage()
        let viewModel = TripItemListViewModel(delete: spy, luggage: luggage)
        let itemID = UUID()

        try await viewModel.delete.deleteTripItem(itemIds: [itemID], luggege: luggage.id)

        #expect(viewModel.luggage?.id == luggage.id)
        #expect(spy.calls.first?.itemIDs == [itemID])
        #expect(spy.calls.first?.luggageID == luggage.id)
    }
}
