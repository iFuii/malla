//
//  ChecklistViewModelTests.swift
//  MallaTests
//

import Foundation
import Testing
@testable import Malla

/// Unit tests for ``ChecklistViewModel`` covering unified loading, item toggling, and capacity warnings.
@MainActor
struct ChecklistViewModelTests {

    /// System-under-test bundle holding the view model, spies, and seeded entities.
    private struct SUT {
        let viewModel: ChecklistViewModel
        let update: SpyUpdateTripUseCase
        let luggage: SpyGetLuggageUseCase
        let getItems: SpyGetTripItemsUseCase
        let createItem: SpyCreateTripItemUseCase
        let deleteItem: SpyDeleteTripItemUseCase
        let updateQuantity: SpyUpdateTripItemQuantityUseCase
        let updateChecked: SpyUpdateTripItemCheckedUseCase
        let first: Luggage
        let second: Luggage
        let shirts: Items
        let sunscreen: Items
    }

    /// A trip with two bags: an essential item in the first, a regular item in the second.
    private func makeLoadedSUT() async -> SUT {
        let first = Fixture.luggage(name: "First", liters: .m) // 40L
        let second = Fixture.luggage(name: "Second", liters: .s) // 22L
        let trip = Fixture.trip(luggageIDs: [first.id, second.id])
        let shirts = Items(name: "Camisetas", quantity: 4, size: 1.5, isEssencial: true, isChecked: false, isReturn: false, luggageID: first.id, tripID: trip.id)
        let sunscreen = Items(name: "Protetor solar", quantity: 1, size: 0.5, isEssencial: false, isChecked: false, isReturn: false, luggageID: second.id, tripID: trip.id)

        let update = SpyUpdateTripUseCase()
        let luggage = SpyGetLuggageUseCase(luggage: [first, second])
        let getItems = SpyGetTripItemsUseCase(items: [shirts, sunscreen])
        let createItem = SpyCreateTripItemUseCase(source: getItems)
        let deleteItem = SpyDeleteTripItemUseCase(source: getItems)
        let updateQuantity = SpyUpdateTripItemQuantityUseCase(source: getItems)
        let updateChecked = SpyUpdateTripItemCheckedUseCase(source: getItems)

        let viewModel = ChecklistViewModel(
            tripID: trip.id,
            getTrips: SpyGetTripUseCase(trips: [trip]),
            updateTrip: update,
            getLuggage: luggage,
            getTripItems: getItems,
            createTripItem: createItem,
            deleteTripItem: deleteItem,
            updateQuantity: updateQuantity,
            updateChecked: updateChecked,
            saveEdits: SaveChecklistEditsUseCase(repository: MockTripItemsRepository())
        )
        await viewModel.load()

        return SUT(
            viewModel: viewModel,
            update: update,
            luggage: luggage,
            getItems: getItems,
            createItem: createItem,
            deleteItem: deleteItem,
            updateQuantity: updateQuantity,
            updateChecked: updateChecked,
            first: first,
            second: second,
            shirts: shirts,
            sunscreen: sunscreen
        )
    }
    
    @Test("Editing details uses the displayed trip and updates the checklist only after saving")
    func saveTripInformation() async throws {
        let sut = await makeLoadedSUT()
        let original = try #require(sut.viewModel.trip)
        let get = SpyGetTripUseCase()
        let editor = PlanTripViewModel(tripID: original.id, getTrips: get,
                                       createTrip: SpyCreateTripUseCase(), updateTrip: sut.update,
                                       getLuggage: sut.luggage, getCities: SpyGetCitiesUseCase())
        sut.viewModel.beginEditing()
        editor.prepareForDetails(original, luggage: sut.viewModel.luggage)
        editor.isRoundTrip = false
        editor.type = .work
        editor.setSelectedLuggageIDs([sut.second.id])
        #expect(get.callCount == 0)
        #expect(sut.viewModel.trip == original)
        #expect(sut.update.updatedTrips.isEmpty)

        await sut.viewModel.stageBags(editor.selectedLuggageIDs, available: editor.availableLuggage)
        let saved = try #require(await editor.generateList(checklistEdits: sut.viewModel.pendingEdits))
        await sut.viewModel.applySavedPlan(saved, luggage: editor.availableLuggage)
        #expect(sut.update.checklistReconciliations == [true])
        #expect(sut.viewModel.trip?.isRoundTrip == false)
        #expect(sut.viewModel.trip?.type == .work)
        #expect(sut.viewModel.selectedLuggageID == sut.second.id)
        #expect(sut.viewModel.items.map(\.id) == [sut.sunscreen.id])
    }

    // MARK: Manual checklist completion
    
    @Test("Partial progress can be reset from another bag, and a failed reset preserves all marks")
    func resetPartialChecklist() async throws {
        let sut = await makeLoadedSUT()
        let model = sut.viewModel
        #expect(!model.canResetChecklist)
        await model.toggle(sut.shirts)
        model.selectedLuggageID = sut.second.id
        let before = model.activeItems
        #expect(model.canResetChecklist)
        #expect(!model.isChecklistCompleted)
        sut.updateChecked.error = SpyError.failed
        await model.resetChecklist()
        #expect(model.activeItems == before)
        #expect(model.errorMessage != nil)
        #expect(!model.isSavingChecklist)

        sut.updateChecked.error = nil
        await model.resetChecklist()
        #expect(model.errorMessage == nil)
        #expect(!model.canResetChecklist)
        #expect(model.activeItems == [sut.shirts, sut.sunscreen])
        #expect(sut.updateChecked.resetTripIDs.count == 2)
    }

    @Test("Editing waits for a pending checkmark and discarding keeps that checkmark")
    func editAfterCheckmark() async {
        let sut = await makeLoadedSUT()
        let model = sut.viewModel
        sut.updateChecked.onCheckStarted = {
            #expect(!model.canBeginEditing)
            model.beginEditing()
            #expect(!model.isEditing)
        }
        await model.toggle(sut.shirts)
        #expect(model.canBeginEditing)
        model.beginEditing()
        await model.remove(sut.shirts.id)
        model.cancelEditing()
        #expect(model.activeItems.first { $0.id == sut.shirts.id }?.isChecked == true)
    }

    @Test("Manual completion should preserve unchecked items")
    func completeChecklistManually() async {
        let sut = await makeLoadedSUT()

        let completed = await sut.viewModel.completeChecklist()

        #expect(completed)
        #expect(sut.viewModel.isChecklistCompleted)
        #expect(sut.viewModel.allChecked == false)
        #expect(sut.viewModel.isReturnCompleted == false)
        #expect(sut.update.updatedTrips.last?.isChecklistManuallyCompleted == true)
    }
    
    @Test("Unchecking an item should reopen a manually completed checklist")
    func uncheckReopensChecklist() async throws {
        let sut = await makeLoadedSUT()

        await sut.viewModel.toggle(sut.shirts)
        await sut.viewModel.completeChecklist()

        #expect(sut.viewModel.isChecklistCompleted)

        let checkedItem = try #require(
            sut.viewModel.activeItems.first {
                $0.id == sut.shirts.id
            }
        )

        await sut.viewModel.toggle(checkedItem)

        #expect(sut.viewModel.isChecklistCompleted == false)
        #expect(sut.viewModel.trip?.isChecklistManuallyCompleted == false)
        #expect(sut.updateChecked.calls.last?.isChecked == false)
    }
    
    @Test("Failed manual completion should restore the previous state")
    func manualCompletionFailure() async {
        let sut = await makeLoadedSUT()

        sut.update.error = SpyError.failed

        let completed = await sut.viewModel.completeChecklist()

        #expect(completed == false)
        #expect(sut.viewModel.isChecklistCompleted == false)
        #expect(sut.viewModel.errorMessage != nil)
    }
    
    @Test("Failed uncheck should preserve manual completion")
    func failedUncheckPreservesCompletion() async throws {
        let sut = await makeLoadedSUT()

        await sut.viewModel.toggle(sut.shirts)
        await sut.viewModel.completeChecklist()

        let checkedItem = try #require(
            sut.viewModel.activeItems.first {
                $0.id == sut.shirts.id
            }
        )

        sut.updateChecked.error = SpyError.failed

        await sut.viewModel.toggle(checkedItem)

        #expect(sut.viewModel.isChecklistCompleted)
        #expect(sut.viewModel.errorMessage != nil)
        #expect(sut.viewModel.activeItems.contains {
            $0.id == checkedItem.id && $0.isChecked
        })
    }
    
    @Test("Adding an item should reopen a completed checklist")
    func addItemReopensChecklist() async {
        let sut = await makeLoadedSUT()

        let completed = await sut.viewModel.completeChecklist()

        #expect(completed)
        #expect(sut.viewModel.isChecklistCompleted)

        let added = await sut.viewModel.addItem(
            name: "Passaporte",
            essential: true,
            quantity: 1
        )

        #expect(added)
        #expect(sut.viewModel.activeItems.contains {
            $0.name == "Passaporte" && $0.isEssencial && !$0.isChecked
        })
        #expect(sut.viewModel.trip?.isChecklistManuallyCompleted == false)
        #expect(!sut.viewModel.isChecklistCompleted)
        #expect(!sut.viewModel.isReturnCompleted)
    }

    // MARK: Loading

    @Test("It should load the trip and select its first bag")
    func load() async {
        let sut = await makeLoadedSUT()

        #expect(sut.viewModel.state == .ready)
        #expect(sut.viewModel.selectedLuggageID == sut.first.id)
        #expect(sut.viewModel.bags.map(\.id) == [sut.first.id, sut.second.id])
        #expect(sut.viewModel.items == [sut.shirts])
        #expect(sut.viewModel.items(essential: true) == [sut.shirts])
        #expect(sut.viewModel.items(essential: false).isEmpty)
    }

    @Test("Loading requests one unified checklist and switching bags filters it locally")
    func unifiedChecklistAcrossBags() async throws {
        let sut = await makeLoadedSUT()
        let trip = try #require(sut.viewModel.trip)
        let request = try #require(sut.getItems.checklistCalls.first)
        #expect(request.tripID == trip.id)
        #expect(request.luggages == [sut.first.id, sut.second.id])
        #expect(sut.viewModel.activeItems == [sut.shirts, sut.sunscreen])

        sut.viewModel.selectedLuggageID = sut.second.id
        #expect(sut.viewModel.items == [sut.sunscreen])
        #expect(sut.viewModel.activeItems == [sut.shirts, sut.sunscreen])
        #expect(sut.getItems.checklistCalls.count == 1)
        #expect(sut.getItems.calls.isEmpty)
    }

    @Test("A failed checklist reload reports the error and preserves the last successful result")
    func checklistReloadFailure() async {
        let sut = await makeLoadedSUT()
        let before = sut.viewModel.activeItems
        sut.getItems.error = SpyError.failed

        await sut.viewModel.load()

        #expect(sut.getItems.checklistCalls.count == 2)
        #expect(sut.viewModel.errorMessage == "Não foi possível carregar os itens do checklist.")
        #expect(sut.viewModel.activeItems == before)
    }

    @Test("It should be not found when the trip does not exist")
    func loadNotFound() async {
        let getItems = SpyGetTripItemsUseCase()
        let viewModel = ChecklistViewModel(
            tripID: UUID(),
            getTrips: SpyGetTripUseCase(),
            updateTrip: SpyUpdateTripUseCase(),
            getLuggage: SpyGetLuggageUseCase(),
            getTripItems: getItems,
            createTripItem: SpyCreateTripItemUseCase(source: getItems),
            deleteTripItem: SpyDeleteTripItemUseCase(source: getItems),
            updateQuantity: SpyUpdateTripItemQuantityUseCase(source: getItems),
            updateChecked: SpyUpdateTripItemCheckedUseCase(source: getItems),
            saveEdits: SaveChecklistEditsUseCase(repository: MockTripItemsRepository())
        )

        await viewModel.load()

        #expect(viewModel.state == .notFound)
        #expect(viewModel.trip == nil)
    }

    @Test("It should keep the trip bags when reloading the luggage fails")
    func loadLuggageFailureKeepsBags() async {
        let sut = await makeLoadedSUT()
        sut.luggage.error = SpyError.failed

        await sut.viewModel.loadLuggage()

        #expect(sut.viewModel.trip?.luggageIDs == [sut.first.id, sut.second.id])
        #expect(sut.viewModel.bags.count == 2)
        #expect(sut.viewModel.errorMessage == "Não foi possível carregar as bagagens.")
    }

    @Test("It should drop from the trip a bag that no longer exists")
    func loadLuggageDropsMissingBag() async {
        let sut = await makeLoadedSUT()
        sut.luggage.luggage = [sut.second]

        await sut.viewModel.loadLuggage()

        #expect(sut.viewModel.trip?.luggageIDs == [sut.second.id])
        #expect(sut.viewModel.selectedLuggageID == sut.second.id)
    }

    // MARK: Items

    @Test("It should toggle an item, update luggage occupation progress, and persist via boundary")
    func toggle() async {
        let sut = await makeLoadedSUT()

        await sut.viewModel.toggle(sut.shirts)

        // 4 shirts * 1.5L = 6.0L out of 40L = 0.15
        #expect(abs(sut.viewModel.progress - 0.15) < 0.0001)
        #expect(sut.viewModel.allChecked == false)
        #expect(sut.updateChecked.calls.last?.id == sut.shirts.id)
        #expect(sut.updateChecked.calls.last?.isChecked == true)
    }

    @Test("It should add a trimmed custom item to the selected bag and ignore blank names")
    func addItem() async {
        let sut = await makeLoadedSUT()

        let blankResult = await sut.viewModel.addItem(name: "   ", essential: false)
        #expect(blankResult == false)
        #expect(sut.createItem.requests.isEmpty)

        let addedNonEssential = await sut.viewModel.addItem(name: "  Charger ", essential: false, quantity: 3)
        let addedEssential = await sut.viewModel.addItem(name: "  Passaporte ", essential: true, quantity: 2)
        let clampedQuantity = await sut.viewModel.addItem(name: "Meia", essential: false, quantity: 0)

        #expect(addedNonEssential)
        #expect(addedEssential)
        #expect(clampedQuantity)
        #expect(sut.viewModel.errorMessage == nil)

        let regular = sut.viewModel.items(essential: false).first(where: { $0.name == "Charger" })
        #expect(regular?.luggageID == sut.first.id)
        #expect(regular?.isCustom == true)
        #expect(regular?.isEssencial == false)
        #expect(regular?.quantity == 3)

        let essential = sut.viewModel.items(essential: true).first(where: { $0.name == "Passaporte" })
        #expect(essential?.luggageID == sut.first.id)
        #expect(essential?.isCustom == true)
        #expect(essential?.isEssencial == true)
        #expect(essential?.quantity == 2)

        let socks = sut.viewModel.items(essential: false).first(where: { $0.name == "Meia" })
        #expect(socks?.quantity == 1)
        #expect(sut.createItem.requests.count == 3)
    }

    @Test("It should surface an error when adding an item fails or when no luggage is available")
    func addItemReportsErrorsWithoutFailingSilently() async {
        let sut = await makeLoadedSUT()
        sut.createItem.error = ItemsUseCaseError.notFound

        let failedCreate = await sut.viewModel.addItem(name: "Escova", essential: true)
        #expect(failedCreate == false)
        #expect(sut.viewModel.errorMessage == "Não foi possível adicionar o item.")

        sut.createItem.error = nil
        sut.luggage.luggage = []
        await sut.viewModel.loadLuggage()

        let missingBag = await sut.viewModel.addItem(name: "Casaco", essential: false)
        #expect(missingBag == false)
        #expect(sut.viewModel.errorMessage == "Selecione uma bagagem para adicionar itens.")
    }

    @Test("It should reflect day-based generated quantities in progress while excluding custom items")
    func progressReflectsGeneratedQuantitiesAndIgnoresCustomItems() async {
        let sut = await makeLoadedSUT()
        let addedCustom = await sut.viewModel.addItem(name: "Lembrancinha", essential: false)
        #expect(addedCustom)

        let customItem = sut.viewModel.items(essential: false).first(where: { $0.name == "Lembrancinha" })!
        await sut.viewModel.toggle(sut.shirts)   // 4 * 1.5L = 6.0L on 40L bag = 0.15
        await sut.viewModel.toggle(customItem)   // custom item -> 0L

        #expect(abs(sut.viewModel.progress - 0.15) < 0.0001)
        #expect(sut.viewModel.hasCustomItemsInSelectedBag)
    }

    @Test("It should report whether the selected luggage has essential items")
    func hasEssentialItemsTracksSelectedLuggage() async {
        let sut = await makeLoadedSUT()

        #expect(sut.viewModel.hasEssentialItems == true)

        sut.viewModel.selectedLuggageID = sut.second.id
        #expect(sut.viewModel.hasEssentialItems == false)

        sut.viewModel.selectedLuggageID = sut.first.id
        await sut.viewModel.remove(sut.shirts.id)
        #expect(sut.viewModel.hasEssentialItems == false)
    }

    @Test("Empty sections reflect manual items and discarded edits in the selected bag")
    func emptySectionsDuringEditing() async {
        let sut = await makeLoadedSUT()
        let model = sut.viewModel
        model.beginEditing()
        await model.remove(sut.shirts.id)
        #expect(model.items.isEmpty)

        #expect(model.stageItem(name: "Passaporte", essential: true, quantity: 1))
        #expect(model.hasEssentialItems)
        #expect(model.items(essential: false).isEmpty)

        #expect(model.stageItem(name: "Livro", essential: false, quantity: 1))
        #expect(model.items(essential: false).map(\.name) == ["Livro"])

        model.cancelEditing()
        #expect(model.items.map(\.id) == [sut.shirts.id])
        #expect(model.items(essential: false).isEmpty)
    }

    @Test("It should remove an item")
    func removeItem() async {
        let sut = await makeLoadedSUT()

        await sut.viewModel.remove(sut.shirts.id)

        #expect(sut.viewModel.activeItems == [sut.sunscreen])
        #expect(sut.deleteItem.calls.last?.itemIDs == [sut.shirts.id])
    }

    @Test("It should never set a quantity below one", arguments: [(5, 5), (0, 1), (-3, 1)])
    func setQuantity(input: Int, expected: Int) async {
        let sut = await makeLoadedSUT()

        await sut.viewModel.setQuantity(sut.shirts.id, input)

        #expect(sut.viewModel.items.first?.quantity == expected)
    }

    // MARK: Bags

    @Test("Removing another bag preserves selection and unsaved edits until confirmation")
    func removeUnselectedBag() async {
        let sut = await makeLoadedSUT()
        let model = sut.viewModel
        model.beginEditing()
        await model.setQuantity(sut.shirts.id, 7)
        await model.removeBag(sut.second.id)

        #expect(model.selectedLuggageID == sut.first.id)
        #expect(model.bags.map(\.id) == [sut.first.id])
        #expect(model.items.first?.quantity == 7)
        #expect(model.canRemoveBag)
        await model.removeSelectedBag()
        #expect(!model.hasBags && !model.canRemoveBag)

        model.cancelEditing()
        #expect(model.bags.map(\.id) == [sut.first.id, sut.second.id])
        #expect(model.activeItems == [sut.shirts, sut.sunscreen])
    }

    @Test("Removing the last bag clears the selection and shows an empty checklist")
    func removeSelectedBag() async {
        let sut = await makeLoadedSUT()
        #expect(sut.viewModel.canRemoveBag)

        await sut.viewModel.removeSelectedBag()

        #expect(sut.viewModel.trip?.luggageIDs == [sut.second.id])
        #expect(sut.viewModel.activeItems == [sut.sunscreen])
        #expect(sut.viewModel.canRemoveBag)

        await sut.viewModel.removeSelectedBag()
        #expect(sut.viewModel.trip?.luggageIDs == [])
        #expect(sut.viewModel.selectedLuggageID == nil)
        #expect(sut.viewModel.activeItems.isEmpty)
        #expect(!sut.viewModel.canRemoveBag)
    }

    @Test("It should add only known bags that are not in the trip yet")
    func addBags() async {
        let sut = await makeLoadedSUT()
        let extra = Fixture.luggage(name: "Extra")
        sut.luggage.luggage.append(extra)
        await sut.viewModel.loadLuggage()
        #expect(sut.viewModel.bagsAvailableToAdd.map(\.id) == [extra.id])

        await sut.viewModel.addBags([sut.first.id, UUID(), extra.id])

        #expect(sut.viewModel.trip?.luggageIDs == [sut.first.id, sut.second.id, extra.id])
    }
}
