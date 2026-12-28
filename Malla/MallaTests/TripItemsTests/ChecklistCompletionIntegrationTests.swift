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

    /// Both lists contain the same product, but only the return copy should be editable.
    private struct LegacyChecklist {
        let container: ModelContainer
        let tripID: UUID
        let bagID: UUID
        let outbound: Items
        let returning: Items
    }

    private func makeLegacyChecklist() throws -> LegacyChecklist {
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
        return LegacyChecklist(
            container: container, tripID: trip.id, bagID: bagID, outbound: outbound, returning: returning
        )
    }

    private func makeFactory(in container: ModelContainer) -> AppViewFactory {
        let dependencies = AppDependencies(
            tripRepository: SwiftDataTripRepository(modelContainer: container),
            luggageRepository: SwiftDataLuggageRepository(modelContainer: container),
            tripItemsRepository: SwiftDataTripItemsRepository(modelContainer: container),
            reminderRepository: SwiftDataReminderRepository(modelContainer: container),
            tripLuggageRepository: SwiftDataTripLuggageRepository(modelContainer: container),
            notificationScheduler: MockNotificationScheduler()
        )
        return AppViewFactory(dependencies: dependencies)
    }

    /// Recreates the data access layer so a cached view model cannot satisfy a persistence check.
    private func load(_ tripID: UUID, in container: ModelContainer) async throws -> ChecklistViewModel {
        let factory = makeFactory(in: container)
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
    
    // MARK: - Luggage deletion

    @Test("An older trip saved as complete without bags opens as incomplete")
    func ignoreStaleCompletionWithoutBags() async throws {
        let (_, container) = try mock.makeSUT()
        let model = try mock.seedTrip(in: container)
        model.luggage = []
        model.isChecklistManuallyCompleted = true
        try container.mainContext.save()

        let checklist = try await load(model.id, in: container)
        #expect(checklist.trip?.isChecklistManuallyCompleted == false)
        #expect(!checklist.isChecklistCompleted)
    }

    @Test("Deleting the last registered bag reopens both the checklist and its trip card")
    func deleteLastBagClearsCompletion() async throws {
        let (container, tripID, bagID) = try await makeTrip()
        let checklist = try await load(tripID, in: container)
        try await complete(checklist)
        try await SwiftDataLuggageRepository(modelContainer: container).delete(id: bagID)

        let stored = try #require(ModelContext(container).fetch(FetchDescriptor<TripModel>()).first)
        #expect(stored.isChecklistManuallyCompleted == false)
        #expect(stored.lastDeletedLuggageID == bagID)
        let reloaded = try await load(tripID, in: container)
        #expect(!reloaded.hasBags && !reloaded.isChecklistCompleted)
        let cards = makeFactory(in: container).makeTripListViewModel()
        await cards.loadTrips()
        let card = try #require(cards.trips.first { $0.id == tripID })
        #expect(!cards.isChecklistCompleted(for: card))
    }

    @Test("Deleting luggage should preserve its recovery information")
    func deleteLuggagePreservesRecoveryInformation() async throws {
        let (container, tripID, bagID) = try await makeTrip()

        let luggageRepository = SwiftDataLuggageRepository(
            modelContainer: container
        )
        
        try await luggageRepository.delete(id: bagID)
        let tripRepository = SwiftDataTripRepository(
            modelContainer: container
        )

        let trips = try await tripRepository.get()
        let savedTrip = try #require(trips.first)
        
        #expect(savedTrip.id == tripID)
        #expect(savedTrip.luggageIDs.isEmpty)
        #expect(savedTrip.lastDeletedLuggageID == bagID)
        #expect(savedTrip.lastDeletedLuggageName == "Mala Registrada")
        await #expect(throws: LuggageError.notFound) {
            try await luggageRepository.getLuggage(id: bagID)
        }
    }
    
    @Test("Deleting luggage should preserve checklist items")
    func deleteLuggagePreservesItems() async throws {
        let (container, tripID, bagID) = try await makeTrip()

        let itemsRepository = SwiftDataTripItemsRepository(
            modelContainer: container
        )

        let luggageRepository = SwiftDataLuggageRepository(
            modelContainer: container
        )
        
        let items = try await itemsRepository.getChecklistItems(
            luggages: [bagID],
            tripID: tripID
        )

        let originalItem = try #require(items.first)

        try await itemsRepository.updateChecked(
            id: originalItem.id,
            isChecked: true
        )
        try await luggageRepository.delete(id: bagID)
        
        let reader = SwiftDataTripItemsRepository(
            modelContainer: container
        )

        let savedItems = try await reader.getChecklistItems(
            luggages: [bagID],
            tripID: tripID
        )

        let savedItem = try #require(savedItems.first)
        
        #expect(savedItems.count == 1)
        #expect(savedItem.id == originalItem.id)
        #expect(savedItem.quantity == 3)
        #expect(savedItem.name == "Camisetas")
        #expect(savedItem.isChecked)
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

    @Test("The first check clears manual completion and updates the card", arguments: [false, true])
    func checkingClearsManualCompletion(lastPendingItem: Bool) async throws {
        let (container, tripID, _) = try await makeTrip()
        let original = try await load(tripID, in: container)
        if !lastPendingItem {
            let added = await original.addItem(name: "Passaporte", essential: true)
            try #require(added)
        }
        try await complete(original)

        let factory = makeFactory(in: container)
        let list = factory.makeTripListViewModel()
        await list.loadTrips()
        let before = try #require(list.trips.first)
        try #require(list.isChecklistCompleted(for: before))

        let checklist = factory.makeChecklistViewModel(tripID: tripID)
        await checklist.load()
        let item = try #require(checklist.activeItems.first)
        await checklist.toggle(item)
        #expect(checklist.trip?.isChecklistManuallyCompleted == false)
        #expect(checklist.isChecklistCompleted == lastPendingItem)

        let reloaded = try await load(tripID, in: container)
        #expect(reloaded.activeItems.filter { $0.isChecked }.map(\.id) == [item.id])
        #expect(reloaded.trip?.isChecklistManuallyCompleted == false)
        #expect(reloaded.isChecklistCompleted == lastPendingItem)
        await list.loadTrips()
        let after = try #require(list.trips.first)
        #expect(list.isChecklistCompleted(for: after) == lastPendingItem)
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

    // MARK: - Editing

    @Test("Cancel restores the original selection, items, quantities and manual completion")
    func cancelChecklistEditing() async throws {
        let (container, tripID, bagID) = try await makeTrip()
        let extra = try mock.seedRegisteredLuggage(in: container, name: "Mochila")
        let model = try await load(tripID, in: container)
        try await complete(model)
        let initial = model.activeItems
        let shirts = try #require(initial.first)

        model.beginEditing()
        await model.setQuantity(shirts.id, 9)
        await model.addBags([extra])
        #expect(model.selectedLuggageID == extra)
        #expect(model.stageItem(name: "Livro", essential: false, quantity: 2))
        model.selectedLuggageID = bagID
        await model.remove(shirts.id)
        await model.removeSelectedBag()
        #expect(model.bags.map(\.id) == [extra])

        let during = try await load(tripID, in: container)
        #expect(during.activeItems == initial)
        #expect(during.bags.map(\.id) == [bagID])
        model.cancelEditing()
        #expect(!model.isEditing)
        #expect(model.selectedLuggageID == bagID)
        #expect(model.activeItems == initial)
        #expect(model.isChecklistCompleted)
        let reloaded = try await load(tripID, in: container)
        #expect(reloaded.activeItems == initial)
        #expect(reloaded.trip?.isChecklistManuallyCompleted == true)
        #expect(reloaded.bags.map(\.id) == [bagID])
    }

    @Test("Confirm saves edited quantities, removals and a custom item in the newly selected bag")
    func confirmChecklistEditing() async throws {
        let (container, tripID, bagID) = try await makeTrip()
        let extra = try mock.seedRegisteredLuggage(in: container, name: "Mochila")
        let model = try await load(tripID, in: container)
        let shirts = try #require(model.activeItems.first)
        await model.toggle(shirts)
        let added = await model.addItem(name: "Chinelo", essential: false)
        try #require(added)
        let removed = try #require(model.activeItems.first { $0.name == "Chinelo" })
        try await complete(model)

        model.beginEditing()
        await model.setQuantity(shirts.id, 6)
        await model.remove(removed.id)
        await model.addBags([extra])
        #expect(model.stageItem(name: "Livro", essential: false, quantity: 2))
        let saved = await model.saveAndFinishEditing()
        #expect(saved)
        #expect(!model.isEditing)
        let reloaded = try await load(tripID, in: container)
        #expect(reloaded.trip?.luggageIDs == [bagID, extra])
        #expect(!reloaded.isChecklistCompleted)
        #expect(reloaded.activeItems.count == 2)
        let changed = try #require(reloaded.activeItems.first { $0.id == shirts.id })
        #expect(changed.quantity == 6)
        #expect(changed.isQuantityEdited == true)
        #expect(changed.isChecked)
        let book = try #require(reloaded.activeItems.first { $0.name == "Livro" })
        #expect(book.luggageID == extra)
        #expect(book.quantity == 2)
        #expect(book.isCustom)
    }

    @Test("A failed confirmation leaves the draft editable and the saved list unchanged")
    func failedEditSaveCanBeCancelled() async throws {
        let (container, tripID, bagID) = try await makeTrip()
        let extra = try mock.seedRegisteredLuggage(in: container, name: "Mochila")
        let model = try await load(tripID, in: container)
        let shirts = try #require(model.activeItems.first)
        model.beginEditing()
        await model.setQuantity(shirts.id, 9)
        await model.addBags([extra])
        try await SwiftDataLuggageRepository(modelContainer: container).delete(id: extra)
        let saved = await model.saveAndFinishEditing()
        #expect(!saved)
        #expect(model.isEditing)
        #expect(model.errorMessage != nil)
        #expect(model.activeItems.first?.quantity == 9)
        let persisted = try await load(tripID, in: container)
        #expect(persisted.activeItems == [shirts])
        #expect(persisted.trip?.luggageIDs == [bagID])
        model.cancelEditing()
        #expect(model.activeItems == [shirts])
        #expect(!model.isEditing)
    }

    // MARK: - Reset and trip cards

    @Test("The trip card updates after manual or automatic completion and reset", arguments: [false, true])
    func tripCardFollowsCompletion(manual: Bool) async throws {
        let (container, tripID, _) = try await makeTrip()
        let factory = makeFactory(in: container)
        let list = factory.makeTripListViewModel()
        let checklist = factory.makeChecklistViewModel(tripID: tripID)
        await list.loadTrips()
        let initial = try #require(list.trips.first)
        #expect(!list.isChecklistCompleted(for: initial))
        await checklist.load()
        if manual {
            try await complete(checklist)
        } else {
            let item = try #require(checklist.activeItems.first)
            await checklist.toggle(item)
        }

        await list.loadTrips()
        let completed = try #require(list.filteredTrips.first)
        #expect(list.isChecklistCompleted(for: completed))
        #expect(checklist.canResetChecklist)
        await checklist.resetChecklist()
        #expect(checklist.errorMessage == nil)
        #expect(!checklist.canResetChecklist)
        await list.loadTrips()
        let reopened = try #require(list.filteredTrips.first)
        #expect(!list.isChecklistCompleted(for: reopened))
        let persisted = try await load(tripID, in: container)
        #expect(!persisted.isChecklistCompleted)
        #expect(!persisted.isReturnCompleted)
        #expect(persisted.activeItems.first?.isChecked == false)
    }

    @Test("Reset preserves custom items and edited quantities across bags and isolates shared bags")
    func resetAllBags() async throws {
        let (container, tripID, bagID) = try await makeTrip()
        let extraBag = try mock.seedRegisteredLuggage(in: container, name: "Mochila")
        let other = Fixture.trip(destination: "Recife", luggageIDs: [bagID])
        try await SwiftDataTripRepository(modelContainer: container).create(other)
        let second = try await load(other.id, in: container)
        let added = await second.addItem(name: "Livro", essential: false)
        try #require(added)
        let book = try #require(second.activeItems.first)
        await second.toggle(book)
        try await complete(second)

        let first = try await load(tripID, in: container)
        await first.addBags([extraBag])
        first.selectedLuggageID = extraBag
        let custom = await first.addItem(name: "Chinelo", essential: false, quantity: 2)
        try #require(custom)
        let shirts = try #require(first.activeItems.first { $0.luggageID == bagID })
        await first.setQuantity(shirts.id, 7)
        let expected = first.activeItems
        try #require(expected.count == 2)
        for item in expected { await first.toggle(item) }
        try #require(first.allChecked)
        try await complete(first)

        await first.resetChecklist()
        #expect(first.selectedLuggageID == extraBag)
        #expect(first.activeItems == expected)
        let persisted = try await load(tripID, in: container)
        #expect(persisted.activeItems == expected)
        #expect(!persisted.isChecklistCompleted)
        let unaffected = try await load(other.id, in: container)
        #expect(unaffected.allChecked)
        #expect(unaffected.trip?.isChecklistManuallyCompleted == true)
        let list = makeFactory(in: container).makeTripListViewModel()
        await list.loadTrips()
        #expect(list.trips.filter { list.isChecklistCompleted(for: $0) }.map(\.id) == [other.id])
    }

    @Test("An empty checklist needs explicit completion and can be reopened")
    func emptyChecklistCard() async throws {
        let (container, tripID, _) = try await makeTrip()
        let checklist = try await load(tripID, in: container)
        let item = try #require(checklist.activeItems.first)
        await checklist.remove(item.id)
        try #require(checklist.activeItems.isEmpty)
        let list = makeFactory(in: container).makeTripListViewModel()
        await list.loadTrips()
        let empty = try #require(list.trips.first)
        #expect(!list.isChecklistCompleted(for: empty))
        try await complete(checklist)
        await list.loadTrips()
        let completed = try #require(list.trips.first)
        #expect(list.isChecklistCompleted(for: completed))
        await checklist.resetChecklist()
        let persisted = try await load(tripID, in: container)
        #expect(!persisted.isChecklistCompleted)
        #expect(persisted.activeItems.isEmpty)
    }

    @Test("The card and reset use only the active legacy list")
    func resetLegacyChecklist() async throws {
        let legacy = try makeLegacyChecklist()
        let list = makeFactory(in: legacy.container).makeTripListViewModel()
        await list.loadTrips()
        let trip = try #require(list.trips.first)
        #expect(list.isChecklistCompleted(for: trip))
        let checklist = try await load(legacy.tripID, in: legacy.container)
        await checklist.resetChecklist()
        let reloaded = try await load(legacy.tripID, in: legacy.container)
        #expect(reloaded.activeItems.first?.id == legacy.returning.id)
        #expect(reloaded.activeItems.first?.isChecked == false)
        let stored = try ModelContext(legacy.container).fetch(FetchDescriptor<TripItemModel>())
        #expect(stored.filter { !$0.isReturn }.map(TripItemMapper.toEntity) == [legacy.outbound])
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
        let legacy = try makeLegacyChecklist()
        let loaded = try await load(legacy.tripID, in: legacy.container)
        try #require(loaded.activeItems == [legacy.returning])
        await loaded.remove(legacy.returning.id)
        try #require(loaded.errorMessage == nil)
        #expect(loaded.activeItems.isEmpty)

        let reloaded = try await load(legacy.tripID, in: legacy.container)
        #expect(reloaded.activeItems.isEmpty)
        #expect(!reloaded.isChecklistCompleted)
        let stored = try ModelContext(legacy.container).fetch(FetchDescriptor<TripItemModel>())
        #expect(stored.map(TripItemMapper.toEntity) == [legacy.outbound])
    }

    @Test("Creating a custom item before the first read uses the legacy return list")
    func createBeforeFirstLegacyRead() async throws {
        let legacy = try makeLegacyChecklist()
        let repository = SwiftDataTripItemsRepository(modelContainer: legacy.container)
        let request = CreateItemRequest(
            name: "Passaporte", isCustom: true, luggageID: legacy.bagID, tripID: legacy.tripID
        )
        _ = try await CreateItemUseCase(repository: repository).execute(request)

        let loaded = try await load(legacy.tripID, in: legacy.container)
        #expect(loaded.activeItems.count == 2)
        #expect(loaded.activeItems.contains(legacy.returning))
        let added = try #require(loaded.activeItems.first { $0.id == request.id })
        #expect(added.isReturn)
        #expect(added.isCustom)
        #expect(added.tripID == legacy.tripID)
        #expect(added.luggageID == legacy.bagID)
    }

    @Test("Adding to an emptied legacy checklist reopens it without restoring outbound items")
    func addAfterRemovingLastReturnItem() async throws {
        let legacy = try makeLegacyChecklist()
        let original = try await load(legacy.tripID, in: legacy.container)
        await original.remove(legacy.returning.id)
        try #require(original.errorMessage == nil)
        try #require(original.activeItems.isEmpty)
        try await complete(original)

        let empty = try await load(legacy.tripID, in: legacy.container)
        try #require(empty.activeItems.isEmpty)
        try #require(empty.trip?.isChecklistManuallyCompleted == true)
        let saved = await empty.addItem(name: "Passaporte", essential: true, quantity: 2)
        try #require(saved)
        let added = try #require(empty.activeItems.first { $0.name == "Passaporte" })

        let reloaded = try await load(legacy.tripID, in: legacy.container)
        #expect(reloaded.activeItems == [added])
        #expect(added.isReturn)
        #expect(added.isEssencial)
        #expect(added.quantity == 2)
        #expect(!added.isChecked)
        #expect(reloaded.trip?.isChecklistManuallyCompleted == false)
        #expect(!reloaded.isChecklistCompleted)
        let stored = try ModelContext(legacy.container).fetch(FetchDescriptor<TripItemModel>())
        #expect(stored.filter { !$0.isReturn }.map(TripItemMapper.toEntity) == [legacy.outbound])
    }

    @Test("Changing quantity and check state edits only the legacy return copy")
    func editLegacyReturnItem() async throws {
        let legacy = try makeLegacyChecklist()
        let loaded = try await load(legacy.tripID, in: legacy.container)
        let item = try #require(loaded.activeItems.first)
        try #require(item == legacy.returning)
        await loaded.setQuantity(item.id, 4)
        try #require(loaded.errorMessage == nil)
        await loaded.toggle(item)
        try #require(loaded.errorMessage == nil)

        let reloaded = try await load(legacy.tripID, in: legacy.container)
        var expected = legacy.returning
        expected.quantity = 4
        expected.isQuantityEdited = true
        expected.isChecked = false
        #expect(reloaded.activeItems == [expected])
        let stored = try ModelContext(legacy.container).fetch(FetchDescriptor<TripItemModel>())
        #expect(stored.filter { !$0.isReturn }.map(TripItemMapper.toEntity) == [legacy.outbound])
    }

    @Test("Replanning preserves a legacy return list even when empty", arguments: [false, true])
    func replanLegacyReturnList(empty: Bool) async throws {
        let legacy = try makeLegacyChecklist()
        let repository = SwiftDataTripRepository(modelContainer: legacy.container)
        if empty {
            let loaded = try await load(legacy.tripID, in: legacy.container)
            await loaded.remove(legacy.returning.id)
            try #require(loaded.activeItems.isEmpty)
        }
        let replacement = try mock.seedRegisteredLuggage(in: legacy.container, name: "Outra mala")
        let trips = try await repository.get()
        var edited = try #require(trips.first)
        edited.type = .work
        edited.duration = 9
        edited.luggageIDs = [replacement]
        _ = try await repository.update(edited, reconcilingChecklist: true)

        let reloaded = try await load(legacy.tripID, in: legacy.container)
        var expected = legacy.returning
        expected.luggageID = replacement
        #expect(reloaded.activeItems == (empty ? [] : [expected]))
        let rows = try ModelContext(legacy.container).fetch(FetchDescriptor<TripItemModel>())
        #expect(rows.filter { !$0.isReturn }.map(TripItemMapper.toEntity) == [legacy.outbound])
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
