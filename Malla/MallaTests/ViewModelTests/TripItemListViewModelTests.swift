//
//  TripItemListViewModelTests.swift
//  MallaTests
//

import Foundation
import Testing
@testable import Malla

/// Unit tests for ``TripItemListViewModel`` covering item loading, editing, batch deletion, and errors.
@Suite("TripItemListViewModel")
@MainActor
struct TripItemListViewModelTests {

    private struct SUT {
        let viewModel: TripItemListViewModel
        let luggage: Luggage
        let get: SpyGetTripItemsUseCase
        let create: SpyCreateTripItemUseCase
        let delete: SpyDeleteTripItemUseCase
        let updateQuantity: SpyUpdateTripItemQuantityUseCase
        let updateChecked: SpyUpdateTripItemCheckedUseCase
    }

    private func makeSUT(
        luggage: Luggage? = nil,
        initialItems: [Items] = []
    ) -> SUT {
        let resolvedLuggage = luggage ?? Fixture.luggage(name: "Mala de Bordo", liters: .m)
        let get = SpyGetTripItemsUseCase(items: initialItems)
        let create = SpyCreateTripItemUseCase(source: get)
        let delete = SpyDeleteTripItemUseCase(source: get)
        let updateQuantity = SpyUpdateTripItemQuantityUseCase(source: get)
        let updateChecked = SpyUpdateTripItemCheckedUseCase(source: get)
        let viewModel = TripItemListViewModel(
            luggage: resolvedLuggage,
            get: get,
            create: create,
            delete: delete,
            updateQuantity: updateQuantity,
            updateChecked: updateChecked
        )
        return SUT(
            viewModel: viewModel,
            luggage: resolvedLuggage,
            get: get,
            create: create,
            delete: delete,
            updateQuantity: updateQuantity,
            updateChecked: updateChecked
        )
    }

    // MARK: - Loading & Derived State

    @Test("It should load outbound items sorted alphabetically and expose derived counters")
    func loadSortsItemsAndExposesDerivedState() async {
        let bag = Fixture.luggage(name: "Mala Principal", liters: .l)
        let shirt = Items(name: "Camiseta", quantity: 3, isEssencial: true, isChecked: true, isReturn: false, luggageID: bag.id)
        let toothbrush = Items(name: "Escova", quantity: 1, isEssencial: false, isChecked: false, isReturn: false, luggageID: bag.id)
        let returnCopy = Items(name: "Camiseta Volta", quantity: 3, isEssencial: true, isChecked: false, isReturn: true, luggageID: bag.id)
        let sut = makeSUT(luggage: bag, initialItems: [toothbrush, shirt, returnCopy])

        #expect(sut.viewModel.isLoading)
        #expect(sut.viewModel.luggageName == "Mala Principal")
        #expect(sut.viewModel.luggageCapacityText == "G - 70L")

        await sut.viewModel.load()

        #expect(sut.viewModel.isLoading == false)
        #expect(sut.viewModel.isEmpty == false)
        #expect(sut.viewModel.items?.map(\.name) == ["Camiseta", "Escova"])
        #expect(sut.viewModel.essentials.map(\.id) == [shirt.id])
        #expect(sut.viewModel.regularItems.map(\.id) == [toothbrush.id])
        #expect(sut.viewModel.totalQuantity == 4)
        #expect(sut.viewModel.checkedCount == 1)
        #expect(sut.viewModel.itemsSummaryText == "4 itens")
        #expect(sut.viewModel.showErrorAlert == false)
        #expect(sut.get.calls.first?.luggages == [bag.id])
        #expect(sut.get.calls.first?.isReturn == false)
    }

    @Test("It should resolve luggage lazily when initialized with luggageID")
    func loadResolvesLuggageByID() async {
        let bag = Fixture.luggage(name: "Mochila", liters: .s)
        let item = Items(name: "Carregador", quantity: 1, isEssencial: true, isReturn: false, luggageID: bag.id)
        let getLuggage = SpyGetLuggageUseCase(luggage: [bag])
        let getItems = SpyGetTripItemsUseCase(items: [item])
        let viewModel = TripItemListViewModel(
            luggageID: bag.id,
            getLuggage: getLuggage,
            get: getItems,
            create: SpyCreateTripItemUseCase(source: getItems),
            delete: SpyDeleteTripItemUseCase(source: getItems),
            updateQuantity: SpyUpdateTripItemQuantityUseCase(source: getItems),
            updateChecked: SpyUpdateTripItemCheckedUseCase(source: getItems)
        )

        #expect(viewModel.luggageName == "Itens da bagagem")

        await viewModel.load()

        #expect(getLuggage.requestedIDs == [bag.id])
        #expect(viewModel.luggage?.id == bag.id)
        #expect(viewModel.luggageName == "Mochila")
        #expect(viewModel.luggageCapacityText == "P - 22L")
        #expect(viewModel.itemsSummaryText == "1 item")
    }

    @Test("It should handle initial load failure by showing empty state with error message and preserve items on refresh failure")
    func loadFailureHandling() async {
        let bag = Fixture.luggage()
        let item = Items(name: "Documento", quantity: 1, isEssencial: true, isReturn: false, luggageID: bag.id)
        let sut = makeSUT(luggage: bag, initialItems: [item])
        sut.get.error = ItemsUseCaseError.notFound

        await sut.viewModel.load()

        #expect(sut.viewModel.isLoading == false)
        #expect(sut.viewModel.isEmpty)
        #expect(sut.viewModel.showErrorAlert)
        #expect(sut.viewModel.errorMessage == "Bagagem não encontrada. Volte e tente novamente.")
        #expect(sut.viewModel.emptyStateMessage == sut.viewModel.errorMessage)

        // Succeed once, then fail refresh -> previous items remain intact
        sut.get.error = nil
        sut.viewModel.showErrorAlert = false
        await sut.viewModel.load()
        #expect(sut.viewModel.items?.count == 1)

        sut.get.error = SpyError.failed
        await sut.viewModel.load()
        #expect(sut.viewModel.items?.count == 1)
        #expect(sut.viewModel.showErrorAlert)
        #expect(sut.viewModel.showSuccessAlert == false)
    }

    // MARK: - Create

    @Test("It should create a trimmed custom item, reset draft fields, and show success alert")
    func addItemSuccess() async throws {
        let sut = makeSUT()
        await sut.viewModel.load()

        #expect(sut.viewModel.canAddItem == false)
        sut.viewModel.newItemName = "  Protetor solar  "
        sut.viewModel.newItemQuantity = 2
        sut.viewModel.newItemIsEssential = true
        #expect(sut.viewModel.canAddItem)

        let added = await sut.viewModel.addItem()

        #expect(added)
        #expect(sut.viewModel.newItemName.isEmpty)
        #expect(sut.viewModel.newItemQuantity == 1)
        #expect(sut.viewModel.newItemIsEssential == false)
        #expect(sut.viewModel.showSuccessAlert)
        #expect(sut.viewModel.successMessage == "Item adicionado à bagagem")
        #expect(sut.viewModel.showErrorAlert == false)

        let request = try #require(sut.create.requests.first)
        #expect(request.name == "Protetor solar")
        #expect(request.quantity == 2)
        #expect(request.isEssencial == true)
        #expect(request.isCustom == true)
        #expect(request.luggageID == sut.luggage.id)
        #expect(sut.viewModel.items?.first?.name == "Protetor solar")
    }

    @Test("It should translate domain errors and reset prior success alerts when addItem fails")
    func addItemFailureTranslatesErrors() async {
        let sut = makeSUT()
        await sut.viewModel.load()
        sut.viewModel.showSuccessAlert = true
        sut.viewModel.successMessage = "Anterior"

        let cases: [(ItemsUseCaseError, String)] = [
            (.emptyName, "O nome do item não pode ficar vazio."),
            (.invalidQuantity, "A quantidade deve ser maior que zero."),
            (.emptyIds, "Selecione pelo menos um item."),
            (.emptyLuggage, "Bagagem não encontrada. Volte e tente novamente."),
            (.emptyTrip, "Viagem não encontrada.")
        ]

        for (domainError, expectedMessage) in cases {
            sut.create.error = domainError
            let result = await sut.viewModel.addItem()

            #expect(result == false)
            #expect(sut.viewModel.showSuccessAlert == false)
            #expect(sut.viewModel.showErrorAlert)
            #expect(sut.viewModel.errorMessage == expectedMessage)
        }
    }

    // MARK: - Update Quantity & Checked

    @Test("It should update item quantity on success and keep previous value on failure")
    func setQuantityBehavior() async {
        let bag = Fixture.luggage()
        let item = Items(name: "Meia", quantity: 2, isReturn: false, luggageID: bag.id)
        let sut = makeSUT(luggage: bag, initialItems: [item])
        await sut.viewModel.load()

        let updated = await sut.viewModel.setQuantity(item.id, 5)
        #expect(updated)
        #expect(sut.viewModel.items?.first?.quantity == 5)
        #expect(sut.updateQuantity.calls.first?.quantity == 5)

        sut.updateQuantity.error = ItemsUseCaseError.invalidQuantity
        let failed = await sut.viewModel.setQuantity(item.id, 0)
        #expect(failed == false)
        #expect(sut.viewModel.items?.first?.quantity == 5)
        #expect(sut.viewModel.showErrorAlert)
        #expect(sut.viewModel.errorMessage == "A quantidade deve ser maior que zero.")
    }

    @Test("It should toggle checked state on success and keep previous state on failure")
    func toggleCheckedBehavior() async throws {
        let bag = Fixture.luggage()
        let item = Items(name: "Passaporte", isChecked: false, isReturn: false, luggageID: bag.id)
        let sut = makeSUT(luggage: bag, initialItems: [item])
        await sut.viewModel.load()

        let toggled = await sut.viewModel.toggleChecked(item)
        #expect(toggled)
        #expect(sut.viewModel.items?.first?.isChecked == true)
        #expect(sut.viewModel.checkedCount == 1)

        sut.updateChecked.error = ItemsUseCaseError.notFound
        let updatedItem = try #require(sut.viewModel.items?.first)
        let failed = await sut.viewModel.toggleChecked(updatedItem)
        #expect(failed == false)
        #expect(sut.viewModel.items?.first?.isChecked == true)
        #expect(sut.viewModel.showErrorAlert)
    }

    // MARK: - Selection & Deletion

    @Test("It should manage selection and delete single and batched items")
    func selectionAndDeletion() async {
        let bag = Fixture.luggage()
        let first = Items(name: "Camisa", isReturn: false, luggageID: bag.id)
        let second = Items(name: "Chinelo", isReturn: false, luggageID: bag.id)
        let third = Items(name: "Toalha", isReturn: false, luggageID: bag.id)
        let sut = makeSUT(luggage: bag, initialItems: [first, second, third])
        await sut.viewModel.load()

        // Single delete
        let deletedOne = await sut.viewModel.delete(first.id)
        #expect(deletedOne)
        #expect(sut.viewModel.items?.map(\.id) == [second.id, third.id])
        #expect(sut.viewModel.showSuccessAlert)
        #expect(sut.viewModel.successMessage == "Item removido da bagagem")

        // Selection & batch delete
        sut.viewModel.selectAll()
        #expect(sut.viewModel.isSelectionActive)
        #expect(sut.viewModel.selectedCount == 2)
        #expect(sut.viewModel.canDeleteSelection)

        sut.viewModel.toggleSelection(second.id)
        #expect(sut.viewModel.selectedCount == 1)

        sut.viewModel.selectAll()
        let deletedBatch = await sut.viewModel.deleteSelected()
        #expect(deletedBatch)
        #expect(sut.viewModel.items?.isEmpty == true)
        #expect(sut.viewModel.isSelectionActive == false)
        #expect(sut.viewModel.successMessage == "Itens removidos da bagagem")
        #expect(sut.delete.calls.last?.luggageID == bag.id)
        #expect(Set(sut.delete.calls.last?.itemIDs ?? []) == Set([second.id, third.id]))

        // Empty selection does not invoke boundary
        sut.viewModel.clearSelection()
        let noop = await sut.viewModel.deleteSelected()
        #expect(noop == false)
    }

    @Test("It should keep items intact and show error alert when delete fails")
    func deleteFailurePreservesItems() async {
        let bag = Fixture.luggage()
        let item = Items(name: "Documento", isReturn: false, luggageID: bag.id)
        let sut = makeSUT(luggage: bag, initialItems: [item])
        await sut.viewModel.load()
        sut.delete.error = ItemsUseCaseError.emptyLuggage

        let deleted = await sut.viewModel.delete(item.id)

        #expect(deleted == false)
        #expect(sut.viewModel.items?.count == 1)
        #expect(sut.viewModel.showErrorAlert)
        #expect(sut.viewModel.showSuccessAlert == false)
        #expect(sut.viewModel.errorMessage == "Bagagem não encontrada. Volte e tente novamente.")
    }

    // MARK: - View Hosting Integration

    @Test("TripItemListView should load items on appear")
    func viewLoadsItemsOnAppear() async throws {
        let bag = Fixture.luggage(name: "Mala G", liters: .l)
        let item = Items(name: "Notebook", quantity: 1, isEssencial: true, isReturn: false, luggageID: bag.id)
        let sut = makeSUT(luggage: bag, initialItems: [item])

        let host = try HostedView(TripItemListView(viewModel: sut.viewModel))
        defer { host.close() }

        let loaded = try await waitUntil { sut.viewModel.items?.count == 1 }
        #expect(loaded)
        #expect(sut.viewModel.items?.first?.name == "Notebook")
    }
}
