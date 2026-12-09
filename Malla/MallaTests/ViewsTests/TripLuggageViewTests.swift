//
//  TripLuggageViewTests.swift
//  MallaTests
//

import Foundation
import Testing
@testable import Malla

@MainActor
@Suite(.serialized)
struct TripLuggageViewTests {

    private final class StubCreateTripLuggage: CreateTripLuggageInputBoundary, @unchecked Sendable {
        func create(_ request: CreateTripLuggageRequest) async throws -> CreateTripLuggageResponse {
            CreateTripLuggageResponse(
                name: request.name,
                litersTotal: request.litersTotal,
                trip: request.trip,
                items: request.items
            )
        }
    }

    private final class StubUpdateTripLuggage: UpdateTripLuggageInputBoundary, @unchecked Sendable {
        func update(_ request: UpdateTripLuggageRequest) async throws -> UpdateTripLuggageResponse {
            UpdateTripLuggageResponse(
                id: request.id,
                name: request.name,
                litersTotal: request.litersTotal,
                trip: request.trip,
                items: request.items
            )
        }
    }

    private final class StubDeleteTripLuggage: DeleteTripLuggageInputBoundary, @unchecked Sendable {
        func delete(_ request: DeleteTripLuggageRequest) async throws {}
    }

    private final class SpyGetTripLuggage: GetTripLuggageInputBoundary, @unchecked Sendable {
        private(set) var requestedIDs: [UUID] = []
        var luggage: TripLuggage?

        init(luggage: TripLuggage? = nil) {
            self.luggage = luggage
        }

        func get(id: UUID) async throws -> TripLuggage? {
            requestedIDs.append(id)
            return luggage
        }
    }

    private func makeTripModel() -> TripModel {
        TripModel(
            id: UUID(),
            name: "Recife",
            date: Date.now,
            UFPicture: .pe,
            type: .freeTime,
            duration: 3,
            ufOrigin: .sp,
            ufDestination: .pe,
            origin: "São Paulo",
            destination: "Recife"
        )
    }

    @Test("TripLuggageFormView should load the trip luggage being edited on appear")
    func formLoadsExistingTripLuggage() async throws {
        let luggage = TripLuggage(
            id: UUID(),
            name: "Mala de Bordo",
            litersTotal: .s,
            trip: makeTripModel(),
            items: [TripItemModel(id: UUID(), name: "Camiseta")]
        )
        let get = SpyGetTripLuggage(luggage: luggage)
        let viewModel = TripLuggageViewModel(
            create: StubCreateTripLuggage(),
            update: StubUpdateTripLuggage(),
            delete: StubDeleteTripLuggage(),
            get: get,
            luggageID: luggage.id
        )

        let host = try HostedView(TripLuggageFormView(viewModel: viewModel))
        defer { host.close() }

        let loaded = try await waitUntil { viewModel.state == .ready }
        #expect(loaded)
        #expect(get.requestedIDs == [luggage.id])
        #expect(viewModel.name == "Mala de Bordo")
    }

    @Test("TripLuggageFormView should resolve the owning trip when opened in create mode with tripID")
    func formLoadsOwningTripInCreateMode() async throws {
        let trip = Fixture.trip(destination: "Salvador")
        let getTrips = SpyGetTripUseCase(trips: [trip])
        let viewModel = TripLuggageViewModel(
            create: StubCreateTripLuggage(),
            update: StubUpdateTripLuggage(),
            delete: StubDeleteTripLuggage(),
            get: SpyGetTripLuggage(),
            getTrips: getTrips,
            tripID: trip.id
        )

        let host = try HostedView(TripLuggageFormView(viewModel: viewModel))
        defer { host.close() }

        let loaded = try await waitUntil { viewModel.state == .ready }
        #expect(loaded)
        #expect(viewModel.trip?.id == trip.id)
        #expect(viewModel.isEditing == false)
    }

    @Test("TripLuggageFormView should not query get boundary when initialized with preloaded luggage")
    func formSkipsGetWhenPreloaded() async throws {
        let luggage = TripLuggage(
            id: UUID(),
            name: "Mochila",
            litersTotal: .m,
            trip: makeTripModel(),
            items: []
        )
        let get = SpyGetTripLuggage()
        let viewModel = TripLuggageViewModel(
            create: StubCreateTripLuggage(),
            update: StubUpdateTripLuggage(),
            delete: StubDeleteTripLuggage(),
            get: get,
            existingLuggage: luggage
        )

        let host = try HostedView(TripLuggageFormView(viewModel: viewModel))
        defer { host.close() }
        try await HostedView.settle()

        #expect(get.requestedIDs.isEmpty)
        #expect(viewModel.state == .ready)
        #expect(viewModel.name == "Mochila")
    }
}
