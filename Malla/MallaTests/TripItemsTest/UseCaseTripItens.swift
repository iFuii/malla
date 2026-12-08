//
//  UseCaseTripItensTests.swift
//  MallaTests
//
//  Created by Pedro Monge Silveira on 03/12/26.
//

import Foundation
import Testing
@testable import Malla

@MainActor
struct UseCaseTripItensTests {
    
    private func makeSUT() -> (sut: CreateItemUseCase, repository: MockTripItemsRepository) {
        let repository = MockTripItemsRepository()
        let sut = CreateItemUseCase(repository: repository, idLuggage: UUID())
        return (sut, repository)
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
        name: String = "Camiseta",
        quantity: Int = 2,
        size: Double? = 2,
        isEssencial: Bool = false,
        trip: TripModel? = nil,
        luggage: TripLuggageModel? = nil
    ) -> CreateItemRequest {
        CreateItemRequest(
            id: UUID(),
            name: name,
            quantity: quantity,
            size: size,
            isEssencial: isEssencial,
            trip: trip,
            luggage: luggage
        )
    }
    
    @Test("It should create an item when request is valid")
    func validItem() async throws {
        let (sut, _) = makeSUT()
        let request = makeRequest(
            name: "Camiseta",
            trip: makeTrip(),
            luggage: makeLuggage()
        )
        
        let item: CreateItemResponse = try await sut.execute(request)
        
        #expect(item.name == "Camiseta")
    }
    
    @Test("It should throw emptyName when name is empty")
    func emptyName() async {
        let (sut, repository) = makeSUT()
        let request = makeRequest(name: "", trip: makeTrip(), luggage: makeLuggage())
        
        await #expect(throws: ItemsUseCaseError.emptyName) {
            try await sut.execute(request)
        }
        #expect(repository.createdItems.isEmpty)
    }
    
    @Test("It should throw emptyName when name has only whitespace")
    func whitespaceName() async {
        let (sut, repository) = makeSUT()
        let request = makeRequest(name: " \n\t ", trip: makeTrip(), luggage: makeLuggage())
        
        await #expect(throws: ItemsUseCaseError.emptyName) {
            try await sut.execute(request)
        }
        #expect(repository.createdItems.isEmpty)
    }
    
    @Test("It should throw invalidQuantity when quantity is zero")
    func zeroQuantity() async {
        let (sut, repository) = makeSUT()
        let request = makeRequest(quantity: 0, trip: makeTrip(), luggage: makeLuggage())
        
        await #expect(throws: ItemsUseCaseError.invalidQuantity) {
            try await sut.execute(request)
        }
        #expect(repository.createdItems.isEmpty)
    }
    
    @Test("It should throw invalidQuantity when quantity is negative")
    func negativeQuantity() async {
        let (sut, repository) = makeSUT()
        let request = makeRequest(quantity: -1, trip: makeTrip(), luggage: makeLuggage())
        
        await #expect(throws: ItemsUseCaseError.invalidQuantity) {
            try await sut.execute(request)
        }
        #expect(repository.createdItems.isEmpty)
    }
    
    @Test("It should throw emptyLuggage when luggage is nil")
    func nilLuggage() async {
        let (sut, repository) = makeSUT()
        let request = makeRequest(trip: makeTrip(), luggage: nil)
        
        await #expect(throws: ItemsUseCaseError.emptyLuggage) {
            try await sut.execute(request)
        }
        #expect(repository.createdItems.isEmpty)
    }
    
    @Test("It should throw error when trip is nil")
    func nilTrip() async {
        let (sut, repository) = makeSUT()
        let request = makeRequest(trip: nil, luggage: makeLuggage())
        
        await #expect(throws: ItemsUseCaseError.emptyLuggage) {
            try await sut.execute(request)
        }
        #expect(repository.createdItems.isEmpty)
    }
}
