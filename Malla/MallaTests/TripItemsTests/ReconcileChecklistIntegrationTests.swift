import Foundation
import SwiftData
import Testing
@testable import Malla

/// Exercises the real planning and checklist flows, with a fresh context for each reload.
@MainActor
struct ReconcileChecklistIntegrationTests {
    private let mock = TripItemMock()

    private struct LocalCities: CityServiceProtocol {
        func getCities(_ uf: UFModel) async throws -> [Municipality] { [] }
    }

    private func factory(_ container: ModelContainer) -> AppViewFactory {
        AppViewFactory(dependencies: AppDependencies(
            tripRepository: SwiftDataTripRepository(modelContainer: container),
            luggageRepository: SwiftDataLuggageRepository(modelContainer: container),
            tripItemsRepository: SwiftDataTripItemsRepository(modelContainer: container),
            reminderRepository: SwiftDataReminderRepository(modelContainer: container),
            tripLuggageRepository: SwiftDataTripLuggageRepository(modelContainer: container),
            cityService: LocalCities(),
            notificationScheduler: MockNotificationScheduler()
        ))
    }

    private func createTrip(_ container: ModelContainer, bag: UUID) async throws -> Trip {
        let plan = factory(container).makePlanTripViewModel(tripID: nil)
        await plan.load()
        let trip = Fixture.trip(luggageIDs: [bag])
        plan.originUF = trip.ufOrigin
        plan.destinationUF = trip.ufDestination
        plan.origin = trip.origin
        plan.destination = trip.destination
        plan.type = trip.type
        plan.startDate = trip.date
        plan.endDate = trip.endDate
        plan.setSelectedLuggageIDs([bag])
        return try #require(await plan.generateList())
    }

    private func load(_ trip: Trip, in container: ModelContainer) async throws -> ChecklistViewModel {
        let list = factory(container).makeChecklistViewModel(tripID: trip.id)
        await list.load()
        try #require(list.errorMessage == nil)
        try #require(list.trip?.id == trip.id)
        return list
    }

    @Test("One confirmation saves manual checklist edits alongside a change in duration")
    func sharedEdit() async throws {
        let (_, container) = try mock.makeSUT()
        let bag = try mock.seedRegisteredLuggage(in: container)
        let trip = try await createTrip(container, bag: bag)
        let list = try await load(trip, in: container)
        let plan = factory(container).makePlanTripViewModel(tripID: trip.id)
        plan.prepareForDetails(trip, luggage: list.luggage)
        list.beginEditing()
        let socks = try #require(list.activeItems.first { $0.catalogID == "socks" })
        let deodorant = try #require(list.activeItems.first { $0.catalogID == "deodorant" })
        await list.setQuantity(socks.id, 9)
        await list.remove(deodorant.id)
        try #require(list.stageItem(name: "Livro", essential: false, quantity: 1))
        plan.endDate = Calendar.current.date(byAdding: .day, value: 5, to: trip.date)

        let saved = try #require(await plan.generateList(checklistEdits: list.pendingEdits))
        await list.applySavedPlan(saved, luggage: plan.availableLuggage)
        let reloaded = try await load(saved, in: container)
        #expect(list.activeItems == reloaded.activeItems)
        #expect(reloaded.trip?.duration == 6)
        #expect(reloaded.activeItems.first { $0.id == socks.id }?.quantity == 9)
        #expect(!reloaded.activeItems.contains { $0.catalogID == "deodorant" })
        #expect(reloaded.activeItems.filter { $0.name == "Livro" }.count == 1)
    }

    @Test("Repeated edits keep checked rows, custom items, overrides and deletions isolated by trip")
    func repeatedEdits() async throws {
        let (_, container) = try mock.makeSUT()
        let bag = try mock.seedRegisteredLuggage(in: container)
        let trip = try await createTrip(container, bag: bag)
        let other = try await createTrip(container, bag: bag)
        let untouched = try await load(other, in: container)
        let list = try await load(trip, in: container)
        let shirts = try #require(list.activeItems.first { $0.catalogID == "shirts" })
        let socks = try #require(list.activeItems.first { $0.catalogID == "socks" })
        let deodorant = try #require(list.activeItems.first { $0.catalogID == "deodorant" })
        await list.toggle(shirts)
        await list.setQuantity(socks.id, 5)
        await list.remove(deodorant.id)
        let added = await list.addItem(name: "Meias", essential: false, quantity: 9)
        try #require(added)
        let custom = try #require(list.activeItems.first { $0.isCustom })
        let completed = await list.completeChecklist()
        try #require(completed)

        let edit = factory(container).makePlanTripViewModel(tripID: trip.id)
        await edit.load()
        for days in [5, 8, 3] {
            edit.endDate = Calendar.current.date(byAdding: .day, value: days - 1, to: trip.date)
            let saved = try #require(await edit.generateList())
            #expect(saved.duration == days)
            let result = try await load(saved, in: container)
            let updated = try #require(result.activeItems.first { $0.id == shirts.id })
            #expect(updated.quantity == days)
            #expect(updated.isChecked)
            #expect(updated.isQuantityEdited == false)
            let manual = try #require(result.activeItems.first { $0.id == socks.id })
            #expect(manual.quantity == 5)
            #expect(manual.isQuantityEdited == true)
            #expect(result.activeItems.contains(custom))
            #expect(!result.activeItems.contains { $0.catalogID == "deodorant" })
            #expect(result.activeItems.count == 15)
            #expect(result.trip?.isChecklistManuallyCompleted == true)
        }
        let unaffected = try await load(other, in: container)
        #expect(unaffected.activeItems == untouched.activeItems)
    }

    @Test("Switching purposes remembers deleted extras and reopens a completed list for new items")
    func changePurposeTwice() async throws {
        let (_, container) = try mock.makeSUT()
        let bag = try mock.seedRegisteredLuggage(in: container)
        let trip = try await createTrip(container, bag: bag)
        let list = try await load(trip, in: container)
        let sunscreen = try #require(list.activeItems.first { $0.catalogID == "sunscreen" })
        await list.remove(sunscreen.id)
        let completed = await list.completeChecklist()
        try #require(completed)

        let edit = factory(container).makePlanTripViewModel(tripID: trip.id)
        await edit.load()
        edit.type = .work
        let workTrip = try #require(await edit.generateList())
        #expect(!workTrip.isChecklistManuallyCompleted)
        let work = try await load(workTrip, in: container)
        #expect(!work.isChecklistCompleted)
        #expect(work.activeItems.filter { !$0.isEssencial }.count == 2)
        #expect(work.activeItems.contains { $0.catalogID == "laptop" })

        let next = factory(container).makePlanTripViewModel(tripID: trip.id)
        await next.load()
        next.type = .freeTime
        let leisureTrip = try #require(await next.generateList())
        let leisure = try await load(leisureTrip, in: container)
        #expect(leisure.activeItems.filter { !$0.isEssencial }.compactMap(\.catalogID) == ["flipFlops"])
    }

    @Test("Replacing a bag moves custom items and redistributes suggestions without duplicating rows")
    func replaceBags() async throws {
        let (_, container) = try mock.makeSUT()
        let old = try mock.seedRegisteredLuggage(in: container)
        let first = try mock.seedRegisteredLuggage(in: container, name: "Mala nova")
        let last = try mock.seedRegisteredLuggage(in: container, name: "Mochila")
        let trip = try await createTrip(container, bag: old)
        let list = try await load(trip, in: container)
        let added = await list.addItem(name: "Remédio", essential: false, quantity: 3)
        try #require(added)
        let custom = try #require(list.activeItems.first { $0.isCustom })
        await list.toggle(custom)

        let edit = factory(container).makePlanTripViewModel(tripID: trip.id)
        await edit.load()
        edit.setSelectedLuggageIDs([first, last])
        let saved = try #require(await edit.generateList())
        let reloaded = try await load(saved, in: container)
        #expect(Set(reloaded.activeItems.map(\.id)) == Set(list.activeItems.map(\.id)))
        #expect(reloaded.activeItems.count == 16)
        let moved = try #require(reloaded.activeItems.first { $0.id == custom.id })
        #expect(moved.luggageID == first)
        #expect(moved.isChecked && moved.quantity == 3)
        #expect(reloaded.activeItems.allSatisfy { $0.luggageID == ($0.isEssencial || $0.isCustom ? first : last) })
        let stored = try ModelContext(container).fetch(FetchDescriptor<TripItemModel>())
        #expect(stored.count == 16)
    }

    @Test("Deleting a retained packed extra prevents it from reappearing on a later edit")
    func removePackedExtra() async throws {
        let (_, container) = try mock.makeSUT()
        let bag = try mock.seedRegisteredLuggage(in: container)
        let trip = try await createTrip(container, bag: bag)
        let list = try await load(trip, in: container)
        let sunscreen = try #require(list.activeItems.first { $0.catalogID == "sunscreen" })
        await list.toggle(sunscreen)

        var workTrip = trip
        workTrip.type = .work
        let repository = SwiftDataTripRepository(modelContainer: container)
        _ = try await repository.update(workTrip, reconcilingChecklist: true)
        let work = try await load(workTrip, in: container)
        try #require(work.activeItems.contains { $0.id == sunscreen.id && $0.isChecked })
        await work.remove(sunscreen.id)
        try #require(work.errorMessage == nil)

        _ = try await repository.update(trip, reconcilingChecklist: true)
        let result = try await load(trip, in: container)
        #expect(!result.activeItems.contains { $0.catalogID == "sunscreen" })
    }

    @Test("Detaching one bag keeps its items out of the remaining bag until reattached", arguments: [0, 1])
    func detachOneBag(index: Int) async throws {
        let (_, container) = try mock.makeSUT()
        let first = try mock.seedRegisteredLuggage(in: container)
        let second = try mock.seedRegisteredLuggage(in: container, name: "Mochila")
        let trip = try await createTrip(container, bag: first)
        let editor = factory(container).makePlanTripViewModel(tripID: trip.id)
        await editor.load()
        editor.setSelectedLuggageIDs([first, second])
        let twoBags = try #require(await editor.generateList())
        let list = try await load(twoBags, in: container)
        let detached = twoBags.luggageIDs[index]
        list.selectedLuggageID = detached
        try #require(await list.addItem(name: "Livro", essential: false, quantity: 2))
        let book = try #require(list.items.first { $0.isCustom })
        await list.toggle(book)
        let original = list.activeItems

        list.beginEditing()
        await list.removeBag(detached)
        editor.setSelectedLuggageIDs(try #require(list.trip).luggageIDs)
        let saved = try #require(await editor.generateList(checklistEdits: list.pendingEdits))
        let remaining = try await load(saved, in: container)
        #expect(remaining.activeItems == original.filter { $0.luggageID != detached })

        remaining.beginEditing()
        await remaining.addBags([detached])
        editor.setSelectedLuggageIDs(try #require(remaining.trip).luggageIDs)
        let restored = try #require(await editor.generateList(checklistEdits: remaining.pendingEdits))
        let reloaded = try await load(restored, in: container)
        #expect(reloaded.activeItems == original)
    }

    @Test("Detaching the last bag saves an empty trip and keeps the bag and its checklist available")
    func detachLastBag() async throws {
        let (_, container) = try mock.makeSUT()
        let bag = try mock.seedRegisteredLuggage(in: container)
        let trip = try await createTrip(container, bag: bag)
        let list = try await load(trip, in: container)
        try #require(await list.addItem(name: "Livro", essential: false, quantity: 2))
        let original = list.activeItems
        try #require(await list.completeChecklist())

        let editor = factory(container).makePlanTripViewModel(tripID: trip.id)
        editor.prepareForDetails(try #require(list.trip), luggage: list.luggage)
        list.beginEditing()
        await list.removeBag(bag)
        #expect(!list.hasBags && list.selectedLuggageID == nil)
        editor.setSelectedLuggageIDs(try #require(list.trip).luggageIDs)
        let saved = try #require(await editor.generateList(checklistEdits: list.pendingEdits))

        let empty = try await load(saved, in: container)
        #expect(empty.trip?.luggageIDs == [] && empty.activeItems.isEmpty)
        #expect(!empty.isChecklistCompleted)
        #expect(empty.bagsAvailableToAdd.map(\.id) == [bag])
        empty.beginEditing()
        await empty.addBags([bag])
        #expect(empty.activeItems == original)
        #expect(empty.recoveryOffer == nil)
    }

    @Test("Restoring a shared bag preserves identity and draft edits only for the selected trip")
    func recoverDeletedBag() async throws {
        let (_, container) = try mock.makeSUT()
        let old = try mock.seedRegisteredLuggage(in: container)
        let trip = try await createTrip(container, bag: old)
        let other = try await createTrip(container, bag: old)
        let before = try await load(trip, in: container)
        let shirts = try #require(before.activeItems.first { $0.catalogID == "shirts" })
        let socks = try #require(before.activeItems.first { $0.catalogID == "socks" })
        await before.toggle(shirts)
        try #require(await before.addItem(name: "Livro", essential: false, quantity: 2))
        let book = try #require(before.activeItems.first { $0.isCustom })
        try #require(await before.completeChecklist())
        try await SwiftDataLuggageRepository(modelContainer: container).delete(id: old)

        let first = try mock.seedRegisteredLuggage(in: container, name: "Mochila")
        let target = try mock.seedRegisteredLuggage(in: container, name: "Mala nova")
        let app = factory(container)
        let list = app.makeChecklistViewModel(tripID: trip.id)
        await list.load()
        let plan = app.makePlanTripViewModel(tripID: trip.id)
        plan.prepareForDetails(try #require(list.trip), luggage: list.luggage)
        list.beginEditing()
        await list.addBags([first, target])
        let offer = try #require(list.recoveryOffer)
        #expect(offer.destinations.map(\.id) == [first, target])
        list.stageRecovery(offer, into: target)
        #expect(list.pendingEdits?.additions.isEmpty == true)
        await list.setQuantity(book.id, 4)
        await list.remove(socks.id)
        plan.setSelectedLuggageIDs([first, target])
        plan.endDate = Calendar.current.date(byAdding: .day, value: 5, to: trip.date)
        let saved = try #require(await plan.generateList(checklistEdits: list.pendingEdits))
        await list.applySavedPlan(saved, luggage: plan.availableLuggage)
        let reloaded = try await load(saved, in: container)
        #expect(list.activeItems == reloaded.activeItems)
        #expect(saved.lastDeletedLuggageID == nil && saved.lastDeletedLuggageName == nil)
        #expect(!saved.isChecklistManuallyCompleted)
        #expect(reloaded.activeItems.count == before.activeItems.count - 1)
        #expect(reloaded.activeItems.allSatisfy { $0.luggageID == target })
        #expect(reloaded.activeItems.contains { $0.id == shirts.id && $0.isChecked && $0.quantity == shirts.quantity })
        #expect(reloaded.activeItems.contains { $0.id == book.id && $0.isCustom && $0.quantity == 4 })
        #expect(!reloaded.activeItems.contains { $0.catalogID == "socks" })
        let untouched = try await load(other, in: container)
        #expect(untouched.trip?.lastDeletedLuggageID == old)
        untouched.beginEditing()
        await untouched.addBags([target])
        #expect(untouched.recoveryOffer?.items.allSatisfy { $0.tripID == other.id } == true)
    }

    @Test("Discarding a preview or declining recovery leaves the original items available")
    func postponeRecovery() async throws {
        let (_, container) = try mock.makeSUT()
        let old = try mock.seedRegisteredLuggage(in: container)
        let trip = try await createTrip(container, bag: old)
        let list = try await load(trip, in: container)
        try await SwiftDataLuggageRepository(modelContainer: container).delete(id: old)
        let first = try mock.seedRegisteredLuggage(in: container, name: "Mochila")
        let second = try mock.seedRegisteredLuggage(in: container, name: "Mala nova")
        await list.load()
        list.beginEditing()
        await list.addBags([first, second])
        let offer = try #require(list.recoveryOffer)
        list.stageRecovery(offer, into: first)
        #expect(!list.activeItems.isEmpty)
        await list.removeSelectedBag()
        #expect(list.pendingEdits?.recovery == nil && list.activeItems.isEmpty)
        await list.addBags([first])
        list.stageRecovery(try #require(list.recoveryOffer), into: first)
        list.cancelEditing()
        #expect(list.activeItems.isEmpty && list.pendingEdits == nil)

        list.beginEditing()
        await list.addBags([second])
        list.dismissRecovery()
        await list.stageBags([second], available: list.luggage)
        #expect(list.recoveryOffer == nil)
        try #require(await list.saveAndFinishEditing())
        let reloaded = try await load(trip, in: container)
        #expect(reloaded.trip?.lastDeletedLuggageID == old && reloaded.activeItems.isEmpty)
        reloaded.beginEditing()
        await reloaded.addBags([first])
        let retry = try #require(reloaded.recoveryOffer)
        #expect(Set(retry.items.map(\.id)) == Set(offer.items.map(\.id)))
    }

    @Test("A missing destination rolls back both the trip edit and its checklist")
    func invalidBagRollsBackEdit() async throws {
        let (_, container) = try mock.makeSUT()
        let bag = try mock.seedRegisteredLuggage(in: container)
        let trip = try await createTrip(container, bag: bag)
        let before = try await load(trip, in: container)
        var invalid = trip
        invalid.type = .work
        invalid.luggageIDs = [UUID()]
        let repository = SwiftDataTripRepository(modelContainer: container)
        await #expect(throws: ItemsUseCaseError.notFound) {
            _ = try await repository.update(invalid, reconcilingChecklist: true)
        }
        let reloaded = try await load(trip, in: container)
        #expect(reloaded.trip?.type == trip.type)
        #expect(reloaded.trip?.luggageIDs == [bag])
        #expect(reloaded.activeItems == before.activeItems)
    }
}
