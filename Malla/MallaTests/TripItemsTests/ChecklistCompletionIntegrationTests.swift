//
//  ChecklistCompletionIntegrationTests.swift
//  MallaTests
//

import Foundation
import SwiftData
import Testing
@testable import Malla

/// Exercises checklist completion through the app's view model, use cases and SwiftData repositories.
/// Each test uses a separate in-memory store. Each reload builds fresh repositories and contexts.
@MainActor
@Suite("Checklist completion · SwiftData")
struct ChecklistCompletionIntegrationTests {
    private let mock = TripItemMock()

    // MARK: - Setup

    /// Seeds a registered bag and a trip containing an unchecked item.
    private func makeTrip() async throws -> (container: ModelContainer, tripID: UUID, bagID: UUID) {
        let (items, container) = try mock.makeSUT()
        let bagID = try mock.seedRegisteredLuggage(in: container)
        let trip = Fixture.trip(luggageIDs: [bagID])
        let trips = SwiftDataTripRepository(modelContainer: container)
        try await trips.create(trip)

        let item = mock.makeItem(
            name: "Camisetas",
            quantity: 3,
            isEssencial: true,
            luggageID: bagID,
            tripID: trip.id
        )
        try await items.create(item, luggage: bagID)
        return (container, trip.id, bagID)
    }

    /// Recreates the data access layer so a cached view model cannot satisfy a persistence check.
    private func load(_ tripID: UUID, in container: ModelContainer) async throws -> ChecklistViewModel {
        let dependencies = AppDependencies(
            tripRepository: SwiftDataTripRepository(modelContainer: container),
            luggageRepository: SwiftDataLuggageRepository(modelContainer: container),
            tripItemsRepository: SwiftDataTripItemsRepository(modelContainer: container),
            reminderRepository: SwiftDataReminderRepository(modelContainer: container),
            tripLuggageRepository: SwiftDataTripLuggageRepository(modelContainer: container),
            notificationScheduler: MockNotificationScheduler()
        )
        let factory = AppViewFactory(dependencies: dependencies)
        let viewModel = factory.makeChecklistViewModel(tripID: tripID)
        await viewModel.load()
        try #require(viewModel.state == .ready)
        try #require(viewModel.trip?.id == tripID)
        try #require(viewModel.errorMessage == nil)
        return viewModel
    }

    private func complete(_ viewModel: ChecklistViewModel) async throws {
        let saved = await viewModel.completeChecklist()
        try #require(saved)
        try #require(viewModel.trip?.isChecklistManuallyCompleted == true)
    }

    // MARK: - Completion

    @Test("Manual completion survives a reload with no checked items and keeps the trip active")
    func manualCompletionPersists() async throws {
        let (container, tripID, _) = try await makeTrip()
        let original = try await load(tripID, in: container)
        let before = original.activeItems
        try #require(before.count == 1)
        try #require(before.first?.isChecked == false)
        try await complete(original)

        let reloaded = try await load(tripID, in: container)
        #expect(reloaded.activeItems == before)
        #expect(reloaded.trip?.isChecklistManuallyCompleted == true)
        #expect(reloaded.isChecklistCompleted)
        #expect(!reloaded.allChecked)
        #expect(!reloaded.isReturnCompleted)
        let stored = try ModelContext(container).fetch(FetchDescriptor<TripItemModel>())
        #expect(stored.map(\.id) == before.map(\.id))
    }

    @Test("Checking an item preserves manual completion while other items remain unchecked")
    func checkingPreservesManualCompletion() async throws {
        let (container, tripID, _) = try await makeTrip()
        let original = try await load(tripID, in: container)
        let added = await original.addItem(name: "Passaporte", essential: true)
        try #require(added)
        try await complete(original)
        let item = try #require(original.activeItems.first)
        await original.toggle(item)

        let reloaded = try await load(tripID, in: container)
        #expect(reloaded.activeItems.count == 2)
        #expect(reloaded.activeItems.filter { $0.isChecked }.map(\.id) == [item.id])
        #expect(!reloaded.allChecked)
        #expect(reloaded.trip?.isChecklistManuallyCompleted == true)
        #expect(reloaded.isChecklistCompleted)
    }

    @Test("Unchecking a previously checked item reopens the saved checklist")
    func uncheckingReopensChecklist() async throws {
        let (container, tripID, _) = try await makeTrip()
        let original = try await load(tripID, in: container)
        let added = await original.addItem(name: "Chinelo", essential: false)
        try #require(added)
        let shirts = try #require(original.activeItems.first { $0.name == "Camisetas" })
        await original.toggle(shirts)
        try #require(!original.allChecked)
        try await complete(original)

        let completed = try await load(tripID, in: container)
        try #require(completed.trip?.isChecklistManuallyCompleted == true)
        let checked = try #require(completed.activeItems.first { $0.id == shirts.id && $0.isChecked })
        await completed.toggle(checked)
        try #require(completed.errorMessage == nil)

        let reloaded = try await load(tripID, in: container)
        let updated = try #require(reloaded.activeItems.first { $0.id == shirts.id })
        #expect(!updated.isChecked)
        #expect(updated.quantity == 3)
        #expect(reloaded.trip?.isChecklistManuallyCompleted == false)
        #expect(!reloaded.isChecklistCompleted)
        #expect(!reloaded.isReturnCompleted)
    }

    @Test("Adding an unchecked item reopens the checklist and preserves existing items")
    func addingReopensChecklist() async throws {
        let (container, tripID, _) = try await makeTrip()
        let original = try await load(tripID, in: container)
        let existing = try #require(original.activeItems.first)
        try await complete(original)
        let added = await original.addItem(name: "Passaporte", essential: true)
        try #require(added)

        let reloaded = try await load(tripID, in: container)
        #expect(reloaded.activeItems.count == 2)
        #expect(reloaded.activeItems.contains(existing))
        let newItem = try #require(reloaded.activeItems.first { $0.name == "Passaporte" })
        #expect(newItem.isEssencial)
        #expect(!newItem.isChecked)
        #expect(reloaded.trip?.isChecklistManuallyCompleted == false)
        #expect(!reloaded.isChecklistCompleted)
    }

    @Test("Automatic completion is derived from items and does not set the manual flag")
    func automaticCompletionIsReversible() async throws {
        let (container, tripID, _) = try await makeTrip()
        let original = try await load(tripID, in: container)
        let item = try #require(original.activeItems.first)
        await original.toggle(item)

        let completed = try await load(tripID, in: container)
        try #require(completed.allChecked)
        #expect(completed.isChecklistCompleted)
        #expect(completed.trip?.isChecklistManuallyCompleted == false)
        #expect(!completed.isReturnCompleted)
        let checked = try #require(completed.activeItems.first)
        await completed.toggle(checked)

        let reopened = try await load(tripID, in: container)
        #expect(reopened.activeItems.first?.isChecked == false)
        #expect(!reopened.isChecklistCompleted)
    }

    // MARK: - Shared luggage and legacy records

    @Test("Reopening one trip leaves the other trip's shared bag and completion untouched", arguments: ["add", "uncheck"])
    func sharedBagKeepsTripsIndependent(action: String) async throws {
        let (container, firstID, bagID) = try await makeTrip()
        let other = Fixture.trip(destination: "Recife", luggageIDs: [bagID])
        let trips = SwiftDataTripRepository(modelContainer: container)
        try await trips.create(other)

        let first = try await load(firstID, in: container)
        let second = try await load(other.id, in: container)
        let seeded = await second.addItem(name: "Chinelo", essential: false)
        try #require(seeded)
        let secondItems = second.activeItems
        try #require(secondItems.count == 1)
        if action == "uncheck" {
            let original = try #require(first.activeItems.first)
            await first.toggle(original)
            try #require(first.allChecked)
            let added = await first.addItem(name: "Passaporte", essential: true)
            try #require(added)
        }
        try await complete(first)
        try await complete(second)

        if action == "uncheck" {
            let checked = try #require(first.activeItems.first { $0.isChecked })
            await first.toggle(checked)
            try #require(first.errorMessage == nil)
        } else {
            let added = await first.addItem(name: "Passaporte", essential: true)
            try #require(added)
        }

        let reopened = try await load(firstID, in: container)
        let unaffected = try await load(other.id, in: container)
        #expect(reopened.activeItems.count == 2)
        #expect(reopened.activeItems.allSatisfy { $0.tripID == firstID && !$0.isChecked })
        #expect(reopened.trip?.isChecklistManuallyCompleted == false)
        #expect(!reopened.isChecklistCompleted)
        #expect(unaffected.activeItems == secondItems)
        #expect(unaffected.trip?.isChecklistManuallyCompleted == true)
        #expect(unaffected.isChecklistCompleted)
        #expect(!unaffected.isReturnCompleted)
    }

    @Test("Removing the last legacy return item keeps the checklist empty without deleting outbound data")
    func emptyLegacyChecklistStaysEmpty() async throws {
        let (_, container) = try mock.makeSUT()
        let trip = try mock.seedTrip(in: container)
        let bagID = try mock.seedRegisteredLuggage(in: container)
        trip.luggage = [bagID]
        let bag = TripLuggageModel(id: bagID, name: "Mala", litersTotal: .m, trip: trip, itens: [])
        container.mainContext.insert(bag)
        try container.mainContext.save()
        let outbound = try mock.seedItem(in: container, luggageID: bagID, name: "Camisetas", quantity: 5)
        let returning = try mock.seedItem(
            in: container, luggageID: bagID, name: "Camisetas", quantity: 2, isChecked: true, isReturn: true
        )
        try #require(trip.usesLegacyReturnItems == nil)

        let loaded = try await load(trip.id, in: container)
        try #require(loaded.activeItems == [returning])
        await loaded.remove(returning.id)
        try #require(loaded.errorMessage == nil)
        #expect(loaded.activeItems.isEmpty)

        let reloaded = try await load(trip.id, in: container)
        #expect(reloaded.activeItems.isEmpty)
        #expect(!reloaded.isChecklistCompleted)
        let stored = try ModelContext(container).fetch(FetchDescriptor<TripItemModel>())
        #expect(stored.map(TripItemMapper.toEntity) == [outbound])
    }

    @Test("A stored nil completion flag is read as false")
    func missingManualFlagDefaultsToFalse() async throws {
        let (_, container) = try mock.makeSUT()
        let legacy = try mock.seedTrip(in: container)
        try #require(legacy.isChecklistManuallyCompleted == nil)

        let reloaded = try await load(legacy.id, in: container)
        #expect(reloaded.trip?.isChecklistManuallyCompleted == false)
        #expect(!reloaded.isChecklistCompleted)
    }
}
