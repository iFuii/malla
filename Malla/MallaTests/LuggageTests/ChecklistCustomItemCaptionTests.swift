//
//  ChecklistCustomItemCaptionTests.swift
//  MallaTests
//

import Foundation
import Testing
@testable import Malla

/// Unit tests verifying custom-item informational captions and capacity formatting in ``ChecklistViewModel``.
@Suite("Custom Item Informational Caption (#164)")
@MainActor
struct ChecklistCustomItemCaptionTests {

    // MARK: - Mocks

    private final class MockGetTrips: GetTripInputBoundary {
        var trips: [Trip]
        init(trips: [Trip]) { self.trips = trips }
        func getTrip() async throws -> [Trip] { trips }
    }

    private final class MockUpdateTrip: UpdateTripInputBoundary {
        private(set) var updatedTrips: [Trip] = []
        func updateTrip(_ trip: Trip, reconcilingChecklist: Bool) async throws -> Trip {
            updatedTrips.append(trip)
            return trip
        }
    }

    private final class MockGetLuggage: GetLuggageInputBoundary {
        var luggages: [Luggage]
        init(luggages: [Luggage]) { self.luggages = luggages }
        func getAllLuggages() async throws -> [Luggage]? { luggages }
        func getLuggage(id: UUID) async throws -> Luggage? { luggages.first { $0.id == id } }
    }

    // MARK: - Helpers

    private func makeTrip(luggageIDs: [UUID]) -> Trip {
        Trip(
            name: "Florianópolis",
            date: Date.now,
            ufPicture: .sc,
            type: .freeTime,
            duration: 4,
            ufOrigin: .sp,
            ufDestination: .sc,
            origin: "São Paulo",
            destination: "Florianópolis",
            luggageIDs: luggageIDs
        )
    }

    // MARK: - Tests

    @Test("Manually added items are marked as custom and trigger informational captions")
    func addingCustomItemEnablesCaptions() async throws {
        let bag = Luggage(id: UUID(), name: "Mala M", liters: .m, occupation: 1.0)
        let trip = makeTrip(luggageIDs: [bag.id])
        let standardItem = Items(name: "Camisetas", quantity: 3, size: 1.5, isEssencial: true, isReturn: false, luggageID: bag.id, tripID: trip.id)
        let getItems = SpyGetTripItemsUseCase(items: [standardItem])

        let viewModel = ChecklistViewModel(
            tripID: trip.id,
            getTrips: MockGetTrips(trips: [trip]),
            updateTrip: MockUpdateTrip(),
            getLuggage: MockGetLuggage(luggages: [bag]),
            getTripItems: getItems,
            createTripItem: SpyCreateTripItemUseCase(source: getItems),
            deleteTripItem: SpyDeleteTripItemUseCase(source: getItems),
            updateQuantity: SpyUpdateTripItemQuantityUseCase(source: getItems),
            updateChecked: SpyUpdateTripItemCheckedUseCase(source: getItems),
            saveEdits: SaveChecklistEditsUseCase(repository: MockTripItemsRepository()),
        )

        await viewModel.load()

        #expect(viewModel.hasCustomItemsInSelectedBag == false)
        #expect(viewModel.customItemCaption == nil)
        #expect(viewModel.occupationCaption(for: standardItem) == nil)

        await viewModel.addItem(name: "Câmera analógica", essential: false)

        let added = try #require(viewModel.items.first(where: { $0.name == "Câmera analógica" }))
        #expect(added.isCustom == true)
        #expect(viewModel.isCustomNonCalculable(added) == true)
        #expect(viewModel.hasCustomItemsInSelectedBag == true)
        #expect(viewModel.customItemCaption == ChecklistViewModel.customItemOccupationCaption)
        #expect(viewModel.occupationCaption(for: added) == ChecklistViewModel.customItemRowCaption)
    }

    @Test("Custom item caption tracks only the currently selected luggage and clears when removed")
    func captionTracksSelectedLuggageAndRemoval() async throws {
        let bagA = Luggage(id: UUID(), name: "Mala A", liters: .s, occupation: 1.0)
        let bagB = Luggage(id: UUID(), name: "Mala B", liters: .m, occupation: 1.0)
        let trip = makeTrip(luggageIDs: [bagA.id, bagB.id])
        let standardItemA = Items(name: "Documento", quantity: 1, size: 0.2, isEssencial: true, isReturn: false, luggageID: bagA.id, tripID: trip.id)
        let standardItemB = Items(name: "Chinelo", quantity: 1, size: 1.5, isEssencial: false, isReturn: false, luggageID: bagB.id, tripID: trip.id)
        let getItems = SpyGetTripItemsUseCase(items: [standardItemA, standardItemB])

        let viewModel = ChecklistViewModel(
            tripID: trip.id,
            getTrips: MockGetTrips(trips: [trip]),
            updateTrip: MockUpdateTrip(),
            getLuggage: MockGetLuggage(luggages: [bagA, bagB]),
            getTripItems: getItems,
            createTripItem: SpyCreateTripItemUseCase(source: getItems),
            deleteTripItem: SpyDeleteTripItemUseCase(source: getItems),
            updateQuantity: SpyUpdateTripItemQuantityUseCase(source: getItems),
            updateChecked: SpyUpdateTripItemCheckedUseCase(source: getItems),
            saveEdits: SaveChecklistEditsUseCase(repository: MockTripItemsRepository())
        )

        await viewModel.load()
        await viewModel.addItem(name: "Presente", essential: false)

        #expect(viewModel.hasCustomItemsInSelectedBag == true)
        #expect(viewModel.customItemCaption != nil)

        // Switching to bagB (which has only standard items) hides the summary caption
        viewModel.selectedLuggageID = bagB.id
        #expect(viewModel.hasCustomItemsInSelectedBag == false)
        #expect(viewModel.customItemCaption == nil)

        // Switching back and removing the custom item hides the caption
        viewModel.selectedLuggageID = bagA.id
        let customItem = try #require(viewModel.items.first(where: { $0.isCustom }))
        await viewModel.remove(customItem.id)
        #expect(viewModel.hasCustomItemsInSelectedBag == false)
        #expect(viewModel.customItemCaption == nil)
    }

    @Test("ChecklistItem decodes legacy JSON without isCustom as false")
    func backwardCompatibleDecodingForIsCustom() throws {
        let id = UUID()
        let legacyJSON = """
        {
            "id": "\(id.uuidString)",
            "name": "Passagens",
            "quantity": 1,
            "isEssential": true,
            "isChecked": false
        }
        """.data(using: .utf8)!

        let decoded = try JSONDecoder().decode(ChecklistItem.self, from: legacyJSON)
        #expect(decoded.id == id)
        #expect(decoded.isCustom == false)
    }
}
