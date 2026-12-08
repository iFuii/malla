//
//  EvaluateLuggageCapacityTests.swift
//  MallaTests
//

import Foundation
import Testing
@testable import Malla

@Suite("Full Luggage Capacity Warning (#166)")
@MainActor
struct EvaluateLuggageCapacityTests {

    // MARK: - Mocks

    private final class MockGetTrips: GetTripInputBoudary {
        var trips: [Trip]
        init(trips: [Trip]) { self.trips = trips }
        func getTrip() async throws -> [Trip] { trips }
    }

    private final class MockUpdateTrip: UpdateTripInputBoundary {
        private(set) var updatedTrips: [Trip] = []
        func updateTrip(_ trip: Trip) async throws -> Trip {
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

    @Test("ChecklistViewModel activates and clears fullLuggageWarning based on capacity state")
    func viewModelTogglesFullLuggageWarning() async {
        let bag = Luggage(id: UUID(), name: "Mala P", liters: .s, occupation: 1.0)
        let item = ChecklistItem(name: "Documento", quantity: 1, isEssential: true, isChecked: false, luggageID: bag.id)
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
            luggageIDs: [bag.id],
            items: [item]
        )

        let viewModel = ChecklistViewModel(
            tripID: trip.id,
            getTrips: MockGetTrips(trips: [trip]),
            updateTrip: MockUpdateTrip(),
            getLuggage: MockGetLuggage(luggages: [bag])
        )

        await viewModel.load()

        #expect(viewModel.isLuggageFull == false)
        #expect(viewModel.fullLuggageWarning == nil)

        await viewModel.toggle(item)

        #expect(viewModel.isLuggageFull == true)
        #expect(viewModel.fullLuggageWarning != nil)

        await viewModel.toggle(item)

        #expect(viewModel.isLuggageFull == false)
        #expect(viewModel.fullLuggageWarning == nil)
    }
}
