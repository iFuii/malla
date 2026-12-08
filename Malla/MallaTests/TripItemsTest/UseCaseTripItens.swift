//
//  UseCaseTripItens.swift
//  MallaTests
//
//  Created by Pedro Monge Silveira on 03/12/26.
//

import Foundation
import Testing
@testable import Malla

private enum TestRepositoryError: Error, Equatable {
    case persistenceFailure
}

// MARK: - CreateItemUseCase

@Suite("CreateItemUseCase")
@MainActor
struct UseCaseTripItensTests {

    private func makeSUT(luggageID: UUID = UUID()) -> (
        sut: CreateItemUseCase,
        repository: MockTripItemsRepository,
        luggageID: UUID
    ) {
        let repository = MockTripItemsRepository()
        let sut = CreateItemUseCase(repository: repository, idLuggage: luggageID)
        return (sut, repository, luggageID)
    }

    private func makeTrip() -> TripModel {
        TripModel(
            id: UUID(),
            name: "Trip",
            date: Date(),
            UFPicture: .ac,
            type: .freeTime,
            duration: 10,
            ufOrigin: .ac,
            ufDestination: .al,
            origin: "o",
            destination: "d"
        )
    }

    private func makeLuggage() -> TripLuggageModel {
        TripLuggageModel(id: UUID(), name: "Mala", litersTotal: .s, trip: nil, itens: [])
    }

    private func makeRequest(
        id: UUID = UUID(),
        name: String = "Camiseta",
        quantity: Int = 2,
        size: Double? = 2.0,
        isEssencial: Bool = false,
        trip: TripModel? = nil,
        luggage: TripLuggageModel? = nil
    ) -> CreateItemRequest {
        CreateItemRequest(
            id: id,
            name: name,
            quantity: quantity,
            size: size,
            isEssencial: isEssencial,
            trip: trip,
            luggage: luggage
        )
    }

    @Test("It should create an item with trimmed name, preserve all fields, and call repository")
    func validItem() async throws {
        let (sut, repository, luggageID) = makeSUT()
        let requestID = UUID()
        let trip = makeTrip()
        let luggage = makeLuggage()
        let request = makeRequest(
            id: requestID,
            name: "  Camiseta  ",
            quantity: 3,
            size: 1.25,
            isEssencial: true,
            trip: trip,
            luggage: luggage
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
        #expect(created.trip?.id == trip.id)
        #expect(created.luggage?.id == luggage.id)
    }

    @Test("It should create an item when size is nil")
    func validItemWithNilSize() async throws {
        let (sut, repository, _) = makeSUT()
        let request = makeRequest(
            name: "Documentos",
            quantity: 1,
            size: nil,
            isEssencial: true,
            trip: makeTrip(),
            luggage: makeLuggage()
        )

        let response = try await sut.execute(request)

        #expect(response.name == "Documentos")
        #expect(response.size == nil)
        #expect(response.isEssencial == true)
        #expect(repository.createdItems.count == 1)
    }

    @Test("It should throw emptyName when name is empty and not call repository")
    func emptyName() async {
        let (sut, repository, _) = makeSUT()
        let request = makeRequest(name: "", trip: makeTrip(), luggage: makeLuggage())

        await #expect(throws: ItemsUseCaseError.emptyName) {
            try await sut.execute(request)
        }
        #expect(repository.createdItems.isEmpty)
        #expect(repository.stored.isEmpty)
    }

    @Test("It should throw emptyName when name has only whitespace and not call repository")
    func whitespaceName() async {
        let (sut, repository, _) = makeSUT()
        let request = makeRequest(name: " \n\t ", trip: makeTrip(), luggage: makeLuggage())

        await #expect(throws: ItemsUseCaseError.emptyName) {
            try await sut.execute(request)
        }
        #expect(repository.createdItems.isEmpty)
        #expect(repository.stored.isEmpty)
    }

    @Test("It should throw invalidQuantity when quantity is zero and not call repository")
    func zeroQuantity() async {
        let (sut, repository, _) = makeSUT()
        let request = makeRequest(quantity: 0, trip: makeTrip(), luggage: makeLuggage())

        await #expect(throws: ItemsUseCaseError.invalidQuantity) {
            try await sut.execute(request)
        }
        #expect(repository.createdItems.isEmpty)
        #expect(repository.stored.isEmpty)
    }

    @Test("It should throw invalidQuantity when quantity is negative and not call repository")
    func negativeQuantity() async {
        let (sut, repository, _) = makeSUT()
        let request = makeRequest(quantity: -5, trip: makeTrip(), luggage: makeLuggage())

        await #expect(throws: ItemsUseCaseError.invalidQuantity) {
            try await sut.execute(request)
        }
        #expect(repository.createdItems.isEmpty)
        #expect(repository.stored.isEmpty)
    }

    @Test("It should throw emptyLuggage when luggage is nil and not call repository")
    func nilLuggage() async {
        let (sut, repository, _) = makeSUT()
        let request = makeRequest(trip: makeTrip(), luggage: nil)

        await #expect(throws: ItemsUseCaseError.emptyLuggage) {
            try await sut.execute(request)
        }
        #expect(repository.createdItems.isEmpty)
        #expect(repository.stored.isEmpty)
    }

    @Test("It should throw emptyTrip when trip is nil and not call repository")
    func nilTrip() async {
        let (sut, repository, _) = makeSUT()
        let request = makeRequest(trip: nil, luggage: makeLuggage())

        await #expect(throws: ItemsUseCaseError.emptyTrip) {
            try await sut.execute(request)
        }
        #expect(repository.createdItems.isEmpty)
        #expect(repository.stored.isEmpty)
    }

    @Test("It should validate name before quantity, luggage, and trip")
    func validationPrecedence() async {
        let (sut, repository, _) = makeSUT()
        let request = makeRequest(name: " ", quantity: 0, trip: nil, luggage: nil)

        await #expect(throws: ItemsUseCaseError.emptyName) {
            try await sut.execute(request)
        }
        #expect(repository.createdItems.isEmpty)
    }

    @Test("It should propagate domain errors thrown by repository")
    func propagatesRepositoryDomainError() async {
        let (sut, repository, _) = makeSUT()
        repository.errorToThrow = ItemsUseCaseError.notFound
        let request = makeRequest(trip: makeTrip(), luggage: makeLuggage())

        await #expect(throws: ItemsUseCaseError.notFound) {
            try await sut.execute(request)
        }
        #expect(repository.createdItems.isEmpty)
    }

    @Test("It should propagate unexpected errors thrown by repository")
    func propagatesRepositoryUnexpectedError() async {
        let (sut, repository, _) = makeSUT()
        repository.errorToThrow = TestRepositoryError.persistenceFailure
        let request = makeRequest(trip: makeTrip(), luggage: makeLuggage())

        await #expect(throws: TestRepositoryError.persistenceFailure) {
            try await sut.execute(request)
        }
    }
}

// MARK: - DeleteTripItemUseCase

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
        let itemA = Items(name: "Escova", quantity: 1, isEssencial: true)
        let itemB = Items(name: "Toalha", quantity: 1, isEssencial: false)
        repository.seed([itemA, itemB])

        try await sut.deleteTripItem(itemIds: [itemA.id], luggege: luggageID)

        #expect(repository.deletedCalls.count == 1)
        #expect(repository.deletedCalls.first?.ids == [itemA.id])
        #expect(repository.deletedCalls.first?.luggageID == luggageID)
        #expect(repository.stored.map(\.id) == [itemB.id])
    }

    @Test("It should delete multiple items in batch")
    func deleteMultipleItemsSuccess() async throws {
        let (sut, repository) = makeSUT()
        let luggageID = UUID()
        let itemA = Items(name: "Camisa", quantity: 2, isEssencial: false)
        let itemB = Items(name: "Calça", quantity: 1, isEssencial: false)
        repository.seed([itemA, itemB])

        try await sut.deleteTripItem(itemIds: [itemA.id, itemB.id], luggege: luggageID)

        #expect(repository.deletedCalls.count == 1)
        #expect(repository.deletedCalls.first?.ids == [itemA.id, itemB.id])
        #expect(repository.deletedCalls.first?.luggageID == luggageID)
        #expect(repository.stored.isEmpty)
    }

    @Test("It should throw emptyIds when itemIds is empty and not call repository")
    func deleteWithEmptyIDsThrows() async {
        let (sut, repository) = makeSUT()

        await #expect(throws: ItemsUseCaseError.emptyIds) {
            try await sut.deleteTripItem(itemIds: [], luggege: UUID())
        }
        #expect(repository.deletedCalls.isEmpty)
    }

    @Test("It should propagate ItemsUseCaseError.notFound from repository")
    func deletePropagatesNotFound() async {
        let (sut, repository) = makeSUT()
        repository.errorToThrow = ItemsUseCaseError.notFound

        await #expect(throws: ItemsUseCaseError.notFound) {
            try await sut.deleteTripItem(itemIds: [UUID()], luggege: UUID())
        }
    }

    @Test("It should propagate ItemsUseCaseError.emptyLuggage from repository")
    func deletePropagatesEmptyLuggage() async {
        let (sut, repository) = makeSUT()
        repository.errorToThrow = ItemsUseCaseError.emptyLuggage

        await #expect(throws: ItemsUseCaseError.emptyLuggage) {
            try await sut.deleteTripItem(itemIds: [UUID()], luggege: UUID())
        }
    }

    @Test("It should propagate unexpected repository errors")
    func deletePropagatesUnexpectedError() async {
        let (sut, repository) = makeSUT()
        repository.errorToThrow = TestRepositoryError.persistenceFailure

        await #expect(throws: TestRepositoryError.persistenceFailure) {
            try await sut.deleteTripItem(itemIds: [UUID()], luggege: UUID())
        }
    }
}

// MARK: - GetTripItenUseCase

@Suite("GetTripItenUseCase")
@MainActor
struct GetTripItenUseCaseTests {

    private func makeSUT() -> (
        sut: GetTripItenUseCase,
        tripItemsRepository: MockTripItemsRepository,
        luggageRepository: MockLuggageRepository
    ) {
        let tripItemsRepository = MockTripItemsRepository()
        let luggageRepository = MockLuggageRepository()
        let sut = GetTripItenUseCase(
            tripItemsRepository: tripItemsRepository,
            luggageRepository: luggageRepository
        )
        return (sut, tripItemsRepository, luggageRepository)
    }

    @Test("It should look up the luggage and return an empty array for an existing luggage (current stub behavior)")
    func getReturnsEmptyForExistingLuggage() async throws {
        let (sut, tripItemsRepository, luggageRepository) = makeSUT()
        let luggage = Luggage(id: UUID(), name: "Mala de Bordo", liters: .s, occupation: 2.0)
        try await luggageRepository.add(luggage)

        let result = try await sut.get(luggage: luggage.id)

        #expect(result.isEmpty)
        #expect(luggageRepository.getLuggageCalls == [luggage.id])
        #expect(tripItemsRepository.getItemsCalls.isEmpty)
    }

    @Test("It should throw LuggageError.notFound when luggage repository returns nil")
    func getThrowsNotFoundWhenLuggageIsNil() async {
        let (sut, _, luggageRepository) = makeSUT()
        luggageRepository.returnNilOnGetLuggage = true
        let luggageID = UUID()

        await #expect(throws: LuggageError.notFound) {
            try await sut.get(luggage: luggageID)
        }
        #expect(luggageRepository.getLuggageCalls == [luggageID])
    }

    @Test("It should propagate LuggageError.notFound when luggage does not exist")
    func getPropagatesLuggageNotFound() async {
        let (sut, _, luggageRepository) = makeSUT()
        let unknownID = UUID()

        await #expect(throws: LuggageError.notFound) {
            try await sut.get(luggage: unknownID)
        }
        #expect(luggageRepository.getLuggageCalls == [unknownID])
    }

    @Test("It should propagate unexpected errors from luggage repository")
    func getPropagatesUnexpectedRepositoryError() async {
        let (sut, _, luggageRepository) = makeSUT()
        luggageRepository.errorToThrow = TestRepositoryError.persistenceFailure

        await #expect(throws: TestRepositoryError.persistenceFailure) {
            try await sut.get(luggage: UUID())
        }
    }
}
