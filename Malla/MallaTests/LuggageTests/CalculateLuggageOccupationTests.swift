//
//  CalculateLuggageOccupationTests.swift
//  MallaTests
//

import Foundation
import Testing
@testable import Malla

/// Unit tests verifying luggage volume occupation calculations in ``ChecklistViewModel``.
@Suite("Luggage Occupation Calculation (#162)")
@MainActor
struct CalculateLuggageOccupationTests {

    // MARK: - Mocks

    private final class MockGetTrips: GetTripInputBoundary {
        var trips: [Trip]
        init(trips: [Trip]) { self.trips = trips }
        func getTrip() async throws -> [Trip] { trips }
    }

    private final class MockUpdateTrip: UpdateTripInputBoundary {
        private(set) var updatedTrips: [Trip] = []
        func updateTrip(_ trip: Trip, reconcilingChecklist: Bool, checklistEdits: ChecklistEdits?) async throws -> Trip {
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
            name: "Rio de Janeiro",
            date: Date.now,
            ufPicture: .rj,
            type: .freeTime,
            duration: 3,
            ufOrigin: .sp,
            ufDestination: .rj,
            origin: "São Paulo",
            destination: "Rio de Janeiro",
            luggageIDs: luggageIDs
        )
    }

    // MARK: - Domain / Use Case Tests

    @Test("LitersModel exposes exact numeric capacity in liters for every luggage size")
    func litersModelCapacityValues() {
        #expect(LitersModel.s.capacityLiters == 22)
        #expect(LitersModel.m.capacityLiters == 40)
        #expect(LitersModel.l.capacityLiters == 70)
        #expect(LitersModel.xl.capacityLiters == 90)
    }

    @Test("Use case scales item occupation linearly with selected item quantity")
    func occupationScalesWithItemQuantity() {
        let useCase = CalculateLuggageOccupationUseCase()
        let singleShirt = ChecklistItem(name: "Camisetas", quantity: 1, isChecked: true, unitLiters: 1.5)
        let fiveShirts = ChecklistItem(name: "Camisetas", quantity: 5, isChecked: true, unitLiters: 1.5)

        let singleOccupation = useCase.execute(items: [singleShirt], capacityLiters: 40)
        let fiveOccupation = useCase.execute(items: [fiveShirts], capacityLiters: 40)

        #expect(singleOccupation.occupiedLiters == 1.5)
        #expect(fiveOccupation.occupiedLiters == 7.5)
        #expect(abs(fiveOccupation.rawRatio - (singleOccupation.rawRatio * 5)) < 0.0001)
        #expect(abs(fiveOccupation.clampedProgress - (7.5 / 40.0)) < 0.0001)
    }

    @Test("Use case ignores unchecked items and sums checked items weighted by quantity")
    func ignoresUncheckedAndSumsCheckedItems() {
        let useCase = CalculateLuggageOccupationUseCase()
        let items = [
            ChecklistItem(name: "Camisetas", quantity: 4, isChecked: true, unitLiters: 1.5),   // 6.0L
            ChecklistItem(name: "Chinelo", quantity: 2, isChecked: true, unitLiters: 1.5),     // 3.0L
            ChecklistItem(name: "Notebook", quantity: 3, isChecked: false, unitLiters: 3.5)    // ignored
        ]

        let result = useCase.execute(items: items, capacityLiters: 22)

        #expect(result.occupiedLiters == 9.0)
        #expect(abs(result.clampedProgress - (9.0 / 22.0)) < 0.0001)
    }

    @Test("Use case clamps progress at 1.0 while preserving rawRatio above 1.0 when over capacity")
    func clampsProgressAtOneWhenOverCapacity() {
        let useCase = CalculateLuggageOccupationUseCase()
        let items = [
            ChecklistItem(name: "Camisetas", quantity: 20, isChecked: true, unitLiters: 1.5) // 30L in 22L bag
        ]

        let result = useCase.execute(items: items, capacityLiters: 22)

        #expect(result.occupiedLiters == 30.0)
        #expect(result.rawRatio > 1.0)
        #expect(result.clampedProgress == 1.0)
        #expect(result.percentage == 136)
    }

    @Test("Use case returns zero occupation when capacity is zero or no items are checked")
    func zeroCapacityOrEmptyItems() {
        let useCase = CalculateLuggageOccupationUseCase()
        let checkedItem = ChecklistItem(name: "Camisetas", quantity: 2, isChecked: true, unitLiters: 1.5)

        let zeroCapacity = useCase.execute(items: [checkedItem], capacityLiters: 0)
        let emptyItems = useCase.execute(items: [ChecklistItem](), capacityLiters: 40)

        #expect(zeroCapacity.clampedProgress == 0)
        #expect(zeroCapacity.occupiedLiters == 0)
        #expect(emptyItems.clampedProgress == 0)
        #expect(emptyItems.occupiedLiters == 0)
    }

    @Test("ChecklistItem decodes legacy JSON without unitLiters and use case resolves catalog volume")
    func backwardCompatibleDecodingAndCatalogFallback() throws {
        let id = UUID()
        let legacyJSON = """
        {
            "id": "\(id.uuidString)",
            "name": "Camisetas",
            "quantity": 3,
            "isEssential": true,
            "isChecked": true
        }
        """.data(using: .utf8)!

        let decoded = try JSONDecoder().decode(ChecklistItem.self, from: legacyJSON)
        #expect(decoded.id == id)
        #expect(decoded.unitLiters == nil)

        let useCase = CalculateLuggageOccupationUseCase()
        let occupation = useCase.execute(items: [decoded], capacityLiters: 40)
        #expect(occupation.occupiedLiters == 4.5)
    }

    // MARK: - ViewModel Tests

    @Test("ChecklistViewModel updates progress proportionally when changing item quantity or switching bags")
    func viewModelProgressUpdatesOnQuantityChangeAndBagSwitch() async {
        let smallBag = Luggage(id: UUID(), name: "Mala P", liters: .s, occupation: 1.0)
        let largeBag = Luggage(id: UUID(), name: "Mala G", liters: .l, occupation: 1.0)
        let trip = makeTrip(luggageIDs: [smallBag.id, largeBag.id])

        let shirt = Items(
            name: "Camisetas",
            quantity: 2,
            size: 1.5,
            isEssencial: true,
            isChecked: true,
            isReturn: false,
            luggageID: smallBag.id,
            tripID: trip.id
        )
        let notebook = Items(
            name: "Notebook",
            quantity: 1,
            size: 3.5,
            isEssencial: false,
            isChecked: true,
            isReturn: false,
            luggageID: largeBag.id,
            tripID: trip.id
        )
        let getItems = SpyGetTripItemsUseCase(items: [shirt, notebook])

        let viewModel = ChecklistViewModel(
            tripID: trip.id,
            getTrips: MockGetTrips(trips: [trip]),
            updateTrip: MockUpdateTrip(),
            getLuggage: MockGetLuggage(luggages: [smallBag, largeBag]),
            getTripItems: getItems,
            createTripItem: SpyCreateTripItemUseCase(source: getItems),
            deleteTripItem: SpyDeleteTripItemUseCase(source: getItems),
            updateQuantity: SpyUpdateTripItemQuantityUseCase(source: getItems),
            updateChecked: SpyUpdateTripItemCheckedUseCase(source: getItems),
            saveEdits: SaveChecklistEditsUseCase(repository: MockTripItemsRepository()),
        )

        await viewModel.load()

        // Selected bag is smallBag (22L); 2 shirts = 3.0L
        #expect(abs(viewModel.progress - (3.0 / 22.0)) < 0.0001)

        // Increase shirts from 2x to 8x (12.0L / 22.0L)
        await viewModel.setQuantity(shirt.id, 8)
        #expect(abs(viewModel.progress - (12.0 / 22.0)) < 0.0001)
        #expect(viewModel.occupationSummaryText == "Ocupação da mala • 55%")

        // Switch to largeBag (70L); 1 notebook = 3.5L
        viewModel.selectedLuggageID = largeBag.id
        #expect(abs(viewModel.progress - (3.5 / 70.0)) < 0.0001)
        #expect(viewModel.occupationSummaryText == "Ocupação da mala • 5%")
    }
}
