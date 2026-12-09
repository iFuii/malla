//
//  UseCaseTripItens.swift
//  MallaTests
//
//  Created by Pedro Monge Silveira on 03/12/26.
//

import Foundation
import Testing
@testable import Malla

/// Persistence error stub used to verify error propagation in trip item use case tests.
private enum TestRepositoryError: Error, Equatable {
    case persistenceFailure
}

// MARK: - CreateItemUseCase

/// Unit tests for trip item creation, retrieval, deletion, quantity, checked, and outbound close use cases.
@Suite("CreateItemUseCase")
@MainActor
struct UseCaseTripItensTests {

    private func makeSUT() -> (
        sut: CreateItemUseCase,
        repository: MockTripItemsRepository
    ) {
        let repository = MockTripItemsRepository()
        let sut = CreateItemUseCase(repository: repository)
        return (sut, repository)
    }

    private func makeRequest(
        id: UUID = UUID(),
        name: String = "Camiseta",
        quantity: Int = 2,
        size: Double? = 2.0,
        isEssencial: Bool = false,
        isReturn: Bool = false,
        isCustom: Bool = false,
        luggageID: UUID = UUID(),
        tripID: UUID? = nil
    ) -> CreateItemRequest {
        CreateItemRequest(
            id: id,
            name: name,
            quantity: quantity,
            size: size,
            isEssencial: isEssencial,
            isReturn: isReturn,
            isCustom: isCustom,
            luggageID: luggageID,
            tripID: tripID
        )
    }

    @Test("It should create an item with trimmed name, preserve all fields, and call repository")
    func validItem() async throws {
        let (sut, repository) = makeSUT()
        let requestID = UUID()
        let luggageID = UUID()
        let tripID = UUID()
        let request = makeRequest(
            id: requestID,
            name: "  Camiseta  ",
            quantity: 3,
            size: 1.25,
            isEssencial: true,
            isReturn: true,
            isCustom: true,
            luggageID: luggageID,
            tripID: tripID
        )

        let response = try await sut.execute(request)

        #expect(response.id == requestID)
        #expect(response.name == "Camiseta")
        #expect(response.quantity == 3)
        #expect(response.size == 1.25)
        #expect(response.isEssencial == true)

        #expect(repository.createdItems.count == 1)
        #expect(repository.createdLuggageIDs == [luggageID])
        let created = try #require(repository.createdItems.first)
        #expect(created.id == requestID)
        #expect(created.name == "Camiseta")
        #expect(created.quantity == 3)
        #expect(created.size == 1.25)
        #expect(created.isEssencial == true)
        #expect(created.isChecked == false)
        #expect(created.isReturn == true)
        #expect(created.isCustom == true)
        #expect(created.luggageID == luggageID)
        #expect(created.tripID == tripID)
    }

    @Test("It should create an item when size is nil")
    func validItemWithNilSize() async throws {
        let (sut, repository) = makeSUT()
        let request = makeRequest(
            name: "Documentos",
            quantity: 1,
            size: nil,
            isEssencial: true
        )

        let response = try await sut.execute(request)

        #expect(response.name == "Documentos")
        #expect(response.size == nil)
        #expect(response.isEssencial == true)
        #expect(repository.createdItems.count == 1)
    }

    @Test("It should create both essential and non-essential custom items with matching flags")
    func createsEssentialAndNonEssentialCustomItems() async throws {
        let (sut, repository) = makeSUT()
        let luggageID = UUID()

        let essentialResponse = try await sut.execute(
            makeRequest(
                name: "Remédio",
                quantity: 1,
                size: nil,
                isEssencial: true,
                isCustom: true,
                luggageID: luggageID
            )
        )
        let regularResponse = try await sut.execute(
            makeRequest(
                name: "Guarda-chuva",
                quantity: 2,
                size: nil,
                isEssencial: false,
                isCustom: true,
                luggageID: luggageID
            )
        )

        #expect(essentialResponse.isEssencial == true)
        #expect(regularResponse.isEssencial == false)
        #expect(repository.createdItems.count == 2)
        #expect(repository.createdItems[0].isEssencial == true)
        #expect(repository.createdItems[0].isCustom == true)
        #expect(repository.createdItems[1].isEssencial == false)
        #expect(repository.createdItems[1].isCustom == true)
    }

    @Test("It should throw emptyName when name is empty and not call repository")
    func emptyName() async {
        let (sut, repository) = makeSUT()
        let request = makeRequest(name: "")

        await #expect(throws: ItemsUseCaseError.emptyName) {
            try await sut.execute(request)
        }
        #expect(repository.createdItems.isEmpty)
        #expect(repository.stored.isEmpty)
    }

    @Test("It should throw emptyName when name has only whitespace and not call repository")
    func whitespaceName() async {
        let (sut, repository) = makeSUT()
        let request = makeRequest(name: " \n\t ")

        await #expect(throws: ItemsUseCaseError.emptyName) {
            try await sut.execute(request)
        }
        #expect(repository.createdItems.isEmpty)
        #expect(repository.stored.isEmpty)
    }

    @Test("It should throw invalidQuantity when quantity is zero and not call repository")
    func zeroQuantity() async {
        let (sut, repository) = makeSUT()
        let request = makeRequest(quantity: 0)

        await #expect(throws: ItemsUseCaseError.invalidQuantity) {
            try await sut.execute(request)
        }
        #expect(repository.createdItems.isEmpty)
        #expect(repository.stored.isEmpty)
    }

    @Test("It should throw invalidQuantity when quantity is negative and not call repository")
    func negativeQuantity() async {
        let (sut, repository) = makeSUT()
        let request = makeRequest(quantity: -5)

        await #expect(throws: ItemsUseCaseError.invalidQuantity) {
            try await sut.execute(request)
        }
        #expect(repository.createdItems.isEmpty)
        #expect(repository.stored.isEmpty)
    }

    @Test("It should validate name before quantity")
    func validationPrecedence() async {
        let (sut, repository) = makeSUT()
        let request = makeRequest(name: " ", quantity: 0)

        await #expect(throws: ItemsUseCaseError.emptyName) {
            try await sut.execute(request)
        }
        #expect(repository.createdItems.isEmpty)
    }

    @Test("It should propagate domain errors thrown by repository")
    func propagatesRepositoryDomainError() async {
        let (sut, repository) = makeSUT()
        repository.errorToThrow = ItemsUseCaseError.notFound

        await #expect(throws: ItemsUseCaseError.notFound) {
            try await sut.execute(makeRequest())
        }
        #expect(repository.createdItems.isEmpty)
    }

    @Test("It should propagate unexpected errors thrown by repository")
    func propagatesRepositoryUnexpectedError() async {
        let (sut, repository) = makeSUT()
        repository.errorToThrow = TestRepositoryError.persistenceFailure

        await #expect(throws: TestRepositoryError.persistenceFailure) {
            try await sut.execute(makeRequest())
        }
    }
}

// MARK: - DeleteTripItemUseCase

/// Unit tests for ``DeleteTripItemUseCase``.
@Suite("DeleteTripItemUseCase")
@MainActor
struct DeleteTripItemUseCaseTests {

    private func makeSUT() -> (sut: DeleteTripItemUseCase, repository: MockTripItemsRepository) {
        let repository = MockTripItemsRepository()
        let sut = DeleteTripItemUseCase(repository: repository)
        return (sut, repository)
    }

    @Test("It should delete a single item and forward ids and luggageID to repository")
    func deleteSingleItemSuccess() async throws {
        let (sut, repository) = makeSUT()
        let luggageID = UUID()
        let itemA = Items(name: "Escova", quantity: 1, isEssencial: true, luggageID: luggageID)
        let itemB = Items(name: "Toalha", quantity: 1, isEssencial: false, luggageID: luggageID)
        repository.seed([itemA, itemB])

        try await sut.deleteTripItem(itemIds: [itemA.id], luggage: luggageID)

        #expect(repository.deletedCalls.count == 1)
        #expect(repository.deletedCalls.first?.ids == [itemA.id])
        #expect(repository.deletedCalls.first?.luggageID == luggageID)
        #expect(repository.stored.map(\.id) == [itemB.id])
    }

    @Test("It should delete multiple items in batch")
    func deleteMultipleItemsSuccess() async throws {
        let (sut, repository) = makeSUT()
        let luggageID = UUID()
        let itemA = Items(name: "Camisa", quantity: 2, isEssencial: false, luggageID: luggageID)
        let itemB = Items(name: "Calça", quantity: 1, isEssencial: false, luggageID: luggageID)
        repository.seed([itemA, itemB])

        try await sut.deleteTripItem(itemIds: [itemA.id, itemB.id], luggage: luggageID)

        #expect(repository.deletedCalls.count == 1)
        #expect(repository.deletedCalls.first?.ids == [itemA.id, itemB.id])
        #expect(repository.deletedCalls.first?.luggageID == luggageID)
        #expect(repository.stored.isEmpty)
    }

    @Test("It should throw emptyIds when itemIds is empty and not call repository")
    func deleteWithEmptyIDsThrows() async {
        let (sut, repository) = makeSUT()

        await #expect(throws: ItemsUseCaseError.emptyIds) {
            try await sut.deleteTripItem(itemIds: [], luggage: UUID())
        }
        #expect(repository.deletedCalls.isEmpty)
    }

    @Test("It should propagate ItemsUseCaseError.notFound from repository")
    func deletePropagatesNotFound() async {
        let (sut, repository) = makeSUT()
        repository.errorToThrow = ItemsUseCaseError.notFound

        await #expect(throws: ItemsUseCaseError.notFound) {
            try await sut.deleteTripItem(itemIds: [UUID()], luggage: UUID())
        }
    }

    @Test("It should propagate ItemsUseCaseError.emptyLuggage from repository")
    func deletePropagatesEmptyLuggage() async {
        let (sut, repository) = makeSUT()
        repository.errorToThrow = ItemsUseCaseError.emptyLuggage

        await #expect(throws: ItemsUseCaseError.emptyLuggage) {
            try await sut.deleteTripItem(itemIds: [UUID()], luggage: UUID())
        }
    }

    @Test("It should propagate unexpected repository errors")
    func deletePropagatesUnexpectedError() async {
        let (sut, repository) = makeSUT()
        repository.errorToThrow = TestRepositoryError.persistenceFailure

        await #expect(throws: TestRepositoryError.persistenceFailure) {
            try await sut.deleteTripItem(itemIds: [UUID()], luggage: UUID())
        }
    }
}

// MARK: - GetTripItemUseCase

/// Unit tests for ``GetTripItemUseCase``.
@Suite("GetTripItemUseCase")
@MainActor
struct GetTripItenUseCaseTests {

    private func makeSUT() -> (
        sut: GetTripItemUseCase,
        tripItemsRepository: MockTripItemsRepository
    ) {
        let tripItemsRepository = MockTripItemsRepository()
        let sut = GetTripItemUseCase(tripItemsRepository: tripItemsRepository)
        return (sut, tripItemsRepository)
    }

    @Test("It should return empty array without calling repository when luggages is empty")
    func getReturnsEmptyForEmptyLuggages() async throws {
        let (sut, repository) = makeSUT()

        let result = try await sut.get(luggages: [], isReturn: false)

        #expect(result.isEmpty)
        #expect(repository.getItemsByLuggageCalls.isEmpty)
    }

    @Test("It should delegate to repository filtering by luggages and leg")
    func getReturnsFilteredItemsForLuggagesAndLeg() async throws {
        let (sut, repository) = makeSUT()
        let luggageID = UUID()
        let outbound = Items(name: "Camiseta", quantity: 2, size: 1.5, isEssencial: true, isReturn: false, luggageID: luggageID)
        let returning = Items(name: "Camiseta Volta", quantity: 2, size: 1.5, isEssencial: true, isReturn: true, luggageID: luggageID)
        repository.seed([outbound, returning])

        let outboundResult = try await sut.get(luggages: [luggageID], isReturn: false)
        let returnResult = try await sut.get(luggages: [luggageID], isReturn: true)

        #expect(outboundResult == [outbound])
        #expect(returnResult == [returning])
        #expect(repository.getItemsByLuggageCalls.count == 2)
        #expect(repository.getItemsByLuggageCalls[0].ids == [luggageID])
        #expect(repository.getItemsByLuggageCalls[0].isReturn == false)
        #expect(repository.getItemsByLuggageCalls[1].isReturn == true)
    }

    @Test("It should propagate unexpected errors from trip items repository")
    func getPropagatesUnexpectedRepositoryError() async {
        let (sut, repository) = makeSUT()
        repository.errorToThrow = TestRepositoryError.persistenceFailure

        await #expect(throws: TestRepositoryError.persistenceFailure) {
            try await sut.get(luggages: [UUID()], isReturn: false)
        }
    }
}

// MARK: - UpdateTripItemQuantityUseCase

/// Unit tests for ``UpdateTripItemQuantityUseCase``.
@Suite("UpdateTripItemQuantityUseCase")
@MainActor
struct UpdateTripItemQuantityUseCaseTests {

    private func makeSUT() -> (sut: UpdateTripItemQuantityUseCase, repository: MockTripItemsRepository) {
        let repository = MockTripItemsRepository()
        let sut = UpdateTripItemQuantityUseCase(repository: repository)
        return (sut, repository)
    }

    @Test("It should update quantity when value is positive")
    func updatesPositiveQuantity() async throws {
        let (sut, repository) = makeSUT()
        let item = Items(name: "Meia", quantity: 1)
        repository.seed([item])

        try await sut.execute(id: item.id, quantity: 6)

        #expect(repository.updatedCalls.count == 1)
        #expect(repository.updatedCalls.first?.id == item.id)
        #expect(repository.updatedCalls.first?.quantity == 6)
        #expect(repository.stored.first?.quantity == 6)
    }

    @Test("It should throw invalidQuantity for zero or negative quantities without calling repository", arguments: [0, -1, -10])
    func rejectsNonPositiveQuantity(invalidQuantity: Int) async {
        let (sut, repository) = makeSUT()

        await #expect(throws: ItemsUseCaseError.invalidQuantity) {
            try await sut.execute(id: UUID(), quantity: invalidQuantity)
        }
        #expect(repository.updatedCalls.isEmpty)
    }

    @Test("It should propagate notFound error from repository")
    func propagatesNotFound() async {
        let (sut, repository) = makeSUT()
        repository.errorToThrow = ItemsUseCaseError.notFound

        await #expect(throws: ItemsUseCaseError.notFound) {
            try await sut.execute(id: UUID(), quantity: 2)
        }
    }
}

// MARK: - UpdateTripItemCheckedUseCase

/// Unit tests for ``UpdateTripItemCheckedUseCase``.
@Suite("UpdateTripItemCheckedUseCase")
@MainActor
struct UpdateTripItemCheckedUseCaseTests {

    private func makeSUT() -> (sut: UpdateTripItemCheckedUseCase, repository: MockTripItemsRepository) {
        let repository = MockTripItemsRepository()
        let sut = UpdateTripItemCheckedUseCase(repository: repository)
        return (sut, repository)
    }

    @Test("It should persist checked and unchecked states through repository")
    func updatesCheckedState() async throws {
        let (sut, repository) = makeSUT()
        let item = Items(name: "Passaporte", isChecked: false)
        repository.seed([item])

        try await sut.execute(id: item.id, isChecked: true)
        #expect(repository.stored.first?.isChecked == true)

        try await sut.execute(id: item.id, isChecked: false)
        #expect(repository.stored.first?.isChecked == false)
        #expect(repository.checkedCalls.count == 2)
    }

    @Test("It should propagate repository errors")
    func propagatesRepositoryError() async {
        let (sut, repository) = makeSUT()
        repository.errorToThrow = ItemsUseCaseError.notFound

        await #expect(throws: ItemsUseCaseError.notFound) {
            try await sut.execute(id: UUID(), isChecked: true)
        }
    }
}

// MARK: - CloseOutboundItemsUseCase

/// Unit tests for ``CloseOutboundItemsUseCase``.
@Suite("CloseOutboundItemsUseCase")
@MainActor
struct CloseOutboundItemsUseCaseTests {

    private func makeSUT() -> (sut: CloseOutboundItemsUseCase, repository: MockTripItemsRepository) {
        let repository = MockTripItemsRepository()
        let sut = CloseOutboundItemsUseCase(repository: repository)
        return (sut, repository)
    }

    @Test("It should throw emptyLuggage when luggages is empty and not call repository")
    func throwsWhenLuggagesEmpty() async {
        let (sut, repository) = makeSUT()

        await #expect(throws: ItemsUseCaseError.emptyLuggage) {
            try await sut.execute(luggages: [])
        }
        #expect(repository.closedOutboundCalls.isEmpty)
    }

    @Test("It should copy outbound items to unchecked return items via repository")
    func closesOutboundSuccessfully() async throws {
        let (sut, repository) = makeSUT()
        let luggageID = UUID()
        let tripID = UUID()
        let outbound = Items(name: "Camiseta", quantity: 3, isChecked: true, isReturn: false, luggageID: luggageID, tripID: tripID)
        repository.seed([outbound])

        try await sut.execute(luggages: [luggageID], tripID: tripID)

        #expect(repository.closedOutboundCalls.count == 1)
        #expect(repository.closedOutboundCalls.first?.luggages == [luggageID])
        #expect(repository.closedOutboundCalls.first?.tripID == tripID)
        let returnItems = repository.stored.filter(\.isReturn)
        #expect(returnItems.count == 1)
        #expect(returnItems.first?.name == "Camiseta")
        #expect(returnItems.first?.isChecked == false)
        #expect(returnItems.first?.tripID == tripID)
    }

    @Test("It should propagate repository errors")
    func propagatesError() async {
        let (sut, repository) = makeSUT()
        repository.errorToThrow = TestRepositoryError.persistenceFailure

        await #expect(throws: TestRepositoryError.persistenceFailure) {
            try await sut.execute(luggages: [UUID()])
        }
    }
}
