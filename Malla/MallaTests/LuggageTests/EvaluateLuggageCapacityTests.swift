//
//  EvaluateLuggageCapacityTests.swift
//  MallaTests
//

import Foundation
import Testing
@testable import Malla

/// Unit tests verifying full-luggage capacity warnings in ``ChecklistViewModel``.
@Suite("Full Luggage Capacity Warning (#166)")
@MainActor
struct EvaluateLuggageCapacityTests {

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

    // MARK: - Use Case Tests

    @Test("Use case returns nil when occupation ratio is strictly below 100%")
    func returnsNilWhenBelowCapacity() {
        let useCase = EvaluateLuggageCapacityUseCase()

        #expect(useCase.execute(occupationRatio: 0.0) == nil)
        #expect(useCase.execute(occupationRatio: 0.5) == nil)
        #expect(useCase.execute(occupationRatio: 0.999) == nil)
    }

    @Test("Use case emits full warning when occupation reaches exactly 100%")
    func emitsFullWarningAtExactCapacity() throws {
        let useCase = EvaluateLuggageCapacityUseCase()

        let warning = try #require(useCase.execute(occupationRatio: 1.0))

        #expect(warning.isOverCapacity == false)
        #expect(warning.title == "Mala cheia")
    }

    @Test("Use case emits over-capacity warning when occupation exceeds 100%")
    func emitsOverCapacityWarningAboveMaxCapacity() throws {
        let useCase = EvaluateLuggageCapacityUseCase()

        let warning = try #require(useCase.execute(occupationRatio: 1.25))

        #expect(warning.isOverCapacity == true)
        #expect(warning.title == "Mala acima da capacidade máxima")
    }

    // MARK: - ViewModel Tests

    @Test("ChecklistViewModel activates full and over-capacity warnings based on item quantity and ignores custom items")
    func viewModelTogglesFullLuggageWarning() async throws {
        let bag = Luggage(id: UUID(), name: "Mala P", liters: .s, occupation: 1.0) // 22L
        let trip = Trip(
            name: "Salvador",
            date: Date.now,
            ufPicture: .ba,
            type: .freeTime,
            duration: 2,
            ufOrigin: .sp,
            ufDestination: .ba,
            origin: "São Paulo",
            destination: "Salvador",
            luggageIDs: [bag.id]
        )
        let item = Items(
            name: "Camisetas",
            quantity: 11,
            size: 2.0,
            isEssencial: true,
            isChecked: false,
            isReturn: false,
            luggageID: bag.id,
            tripID: trip.id
        )
        let getItems = SpyGetTripItemsUseCase(items: [item])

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

        #expect(viewModel.isLuggageFull == false)
        #expect(viewModel.fullLuggageWarning == nil)

        // Checking 11 * 2.0L = 22.0L hits exact 100% capacity
        await viewModel.toggle(item)

        let exactWarning = try #require(viewModel.fullLuggageWarning)
        #expect(viewModel.isLuggageFull == true)
        #expect(exactWarning.isOverCapacity == false)
        #expect(exactWarning.title == "Mala cheia")

        // Increasing quantity to 15 (30.0L / 22.0L) exceeds max capacity
        await viewModel.setQuantity(item.id, 15)

        let overWarning = try #require(viewModel.fullLuggageWarning)
        #expect(overWarning.isOverCapacity == true)
        #expect(overWarning.title == "Mala acima da capacidade máxima")
        #expect(viewModel.progress == 1.0)

        // Unchecking clears the warning
        let checkedItem = try #require(viewModel.items.first(where: { $0.id == item.id }))
        await viewModel.toggle(checkedItem)

        #expect(viewModel.isLuggageFull == false)
        #expect(viewModel.fullLuggageWarning == nil)

        // Adding and checking a custom item does NOT contribute to occupation or trigger a warning
        await viewModel.addItem(name: "Violão", essential: false)
        let customItem = try #require(viewModel.items.first(where: { $0.name == "Violão" }))
        await viewModel.toggle(customItem)

        #expect(viewModel.progress == 0)
        #expect(viewModel.isLuggageFull == false)
        #expect(viewModel.hasCustomItemsInSelectedBag == true)
    }
}
