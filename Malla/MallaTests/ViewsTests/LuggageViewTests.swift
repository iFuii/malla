//
//  LuggageViewTests.swift
//  MallaTests
//

import Foundation
import Testing
@testable import Malla

/// Integration tests for ``LuggageListView`` and ``LuggageFormView`` hosted in a SwiftUI hierarchy.
@MainActor
@Suite(.serialized)
struct LuggageViewTests {

    private func makeListViewModel(get: SpyGetLuggageUseCase) -> LuggageListViewModel {
        let delete = DeleteLuggageUseCase(luggageRepository: MockLuggageRepository())
        return LuggageListViewModel(delete: delete, get: get, getTrips: SpyGetTripUseCase())
    }

    private func makeFormViewModel(get: SpyGetLuggageUseCase, luggageID: UUID?) -> SaveLuggageViewModel {
        let repository = MockLuggageRepository()
        return SaveLuggageViewModel(update: UpdateLuggageUseCase(luggageRepository: repository),
                                    create: CreateLuggageUseCase(luggageRepository: repository),
                                    existingItem: nil,
                                    luggageID: luggageID,
                                    get: get)
    }

    @Test("LuggageListView should load the list when it appears")
    func listLoadsOnAppear() async throws {
        let get = SpyGetLuggageUseCase(luggage: [Fixture.luggage()])
        let viewModel = makeListViewModel(get: get)

        let host = try HostedView(LuggageListView(viewModel: viewModel))
        defer { host.close() }

        let loaded = try await waitUntil { viewModel.luggages?.count == 1 }
        #expect(loaded)
    }

    @Test("LuggageListView should reload after the creation sheet is dismissed")
    func listReloadsAfterSheet() async throws {
        let get = SpyGetLuggageUseCase()
        let viewModel = makeListViewModel(get: get)
        let coordinator = Coordinator()
        let host = try HostedView(LuggageListView(viewModel: viewModel), coordinator: coordinator)
        defer { host.close() }
        let appeared = try await waitUntil { viewModel.luggages != nil }
        #expect(appeared)

        get.luggage = [Fixture.luggage()]
        coordinator.presentSheet(.createBag)
        try await HostedView.settle()
        coordinator.dismissSheet()

        let reloaded = try await waitUntil { viewModel.luggages?.count == 1 }
        #expect(reloaded)
    }

    @Test("LuggageListView should reload when navigation returns to the root")
    func listReloadsAfterPop() async throws {
        let get = SpyGetLuggageUseCase()
        let viewModel = makeListViewModel(get: get)
        let coordinator = Coordinator()
        coordinator.currentTab = .luggage
        let host = try HostedView(LuggageListView(viewModel: viewModel), coordinator: coordinator)
        defer { host.close() }
        let appeared = try await waitUntil { viewModel.luggages != nil }
        #expect(appeared)

        get.luggage = [Fixture.luggage()]
        coordinator.push(.bagDetails(UUID()))
        try await HostedView.settle()
        coordinator.pop()

        let reloaded = try await waitUntil { viewModel.luggages?.count == 1 }
        #expect(reloaded)
    }

    @Test("LuggageFormView should load the luggage being edited")
    func formLoadsLuggage() async throws {
        let bag = Fixture.luggage(name: "Blue Backpack")
        let viewModel = makeFormViewModel(get: SpyGetLuggageUseCase(luggage: [bag]), luggageID: bag.id)

        let host = try HostedView(LuggageFormView(viewModel: viewModel))
        defer { host.close() }

        let loaded = try await waitUntil { viewModel.state == .ready }
        #expect(loaded)
        #expect(viewModel.name == "Blue Backpack")
    }

    @Test("A successful creation closes the form after two seconds without a tap")
    func creationClosesAutomatically() async throws {
        let model = makeFormViewModel(get: SpyGetLuggageUseCase(), luggageID: nil)
        let coordinator = Coordinator()
        coordinator.presentSheet(.createBag)
        let host = try HostedView(LuggageFormView(viewModel: model), coordinator: coordinator)
        defer { host.close() }
        try await HostedView.settle()
        model.name = "Mala azul"
        try #require(await model.save())
        let start = ContinuousClock.now
        let closed = try await waitUntil(timeout: .seconds(5)) { coordinator.sheet == nil }
        #expect(closed)
        #expect(start.duration(to: .now) >= .seconds(2))
        #expect(!model.showSuccess)
    }

    @Test("LuggageFormView should not read any luggage when creating")
    func formDoesNotLoadWhenCreating() async throws {
        let get = SpyGetLuggageUseCase()
        let viewModel = makeFormViewModel(get: get, luggageID: nil)

        let host = try HostedView(LuggageFormView(viewModel: viewModel))
        defer { host.close() }
        try await HostedView.settle()

        #expect(get.requestedIDs.isEmpty)
        #expect(viewModel.state == .ready)
    }
}
