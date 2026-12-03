//
//  SwiftDataItemsRepositoryTests.swift
//  MallaTests
//
//  Created by Pedro Monge Silveira on 03/12/26.
//

import Foundation
import Testing
import SwiftData
@testable import Malla

@MainActor
struct SwiftDataItemsRepositoryTests {
    let mock = TripItemMock()
    
    @Test("create saves the item, and getItems returns it by ID.")
    func createPersistsItem() async throws {
        let (repository, container) = try mock.makeSUT()
        
        let luggageID = try mock.seedLuggage(in: container)
        let item = mock.makeItem(name: "Pasta de dentes", quantity: 2)

        try await repository.create(item, luggage: luggageID)

        let resultado = try await repository.getItems(ids: [item.id])
        
        #expect(resultado.count == 1)
        #expect(resultado.first?.name == "Pasta de dentes")
        #expect(resultado.first?.quantity == 2)
    }
    
    @Test("create throws an error when the mailbox does not exist")
        func createThrowsWhenLuggageMissing() async throws {
            let (repository, _) = try mock.makeSUT()

                await #expect(throws: ItemsUseCaseError.notFound) {
                try await repository.create(mock.makeItem(), luggage: UUID())
            }
        }
    
    @Test("getItems returns only the requested IDs")
    func fetchesOnlyRequestedIDs() async throws {
        let (repository, container) = try mock.makeSUT()
        
        let luggageID = try mock.seedLuggage(in: container)
        
        let escova = try mock.seedItem(in: container, luggageID: luggageID, name: "Escova")
        _ = try mock.seedItem(in: container, luggageID: luggageID, name: "Toalha")
        
        let resultado = try await repository.getItems(ids: [escova.id])
        
        #expect(resultado.count == 1)
        #expect(resultado.first?.name == "Escova")
    }
    
    @Test("delete remove vários itens de uma vez")
    func deletesBatch() async throws {
        let (repository, container) = try mock.makeSUT()

            let luggageID = try mock.seedLuggage(in: container)
            let a = try mock.seedItem(in: container, luggageID: luggageID, name: "A")
            let b = try mock.seedItem(in: container, luggageID: luggageID, name: "B")
            let c = try mock.seedItem(in: container, luggageID: luggageID, name: "C")

        try await repository.delete(item: [a.id], luggage: luggageID)

        var restantes = try await repository.getItems(ids: [b.id])
        #expect(restantes.first?.name == "B")
        
        try await repository.delete(item: [b.id, c.id], luggage: luggageID)

        restantes = try await repository.getItems(ids: [b.id, c.id])
        
        #expect(restantes.isEmpty)
    }
    @Test("delete ids is empty")
    func deletesBatchIsEmpty() async throws {
        let (repository, container) = try mock.makeSUT()
        
        let luggageID = try mock.seedLuggage(in: container)

        await #expect(throws: ItemsUseCaseError.emptyIds) {
            try await repository.delete(item: [], luggage: luggageID)
        }

    }
    
    @Test("updateQuantoty just change the quantity")
    func updatesQuantity() async throws {
        let (repository, container) = try mock.makeSUT()
            
        let luggageID = try mock.seedLuggage(in: container)
        let item = try mock.seedItem(in: container, luggageID: luggageID, quantity: 1)
        
        try await repository.updateQuantity(id: item.id, quantity: 3)
        
        let resut = try await repository.getItems(ids: [item.id])
        #expect(resut.first?.quantity == 3)
    }
    
    @Test("updatesQuantity with invalid id")
    func updatesQuantityIvalid() async throws {
        let (repository, _) = try mock.makeSUT()
                    
        await #expect(throws: ItemsUseCaseError.notFound) {
            try await repository.updateQuantity(id: UUID(), quantity: 3)
        }
    }
}

