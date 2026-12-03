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

@Suite("SwiftDataItemsRepository")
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
        let toalha = try mock.seedItem(in: container, luggageID: luggageID, name: "Toalha")
        
        let resultado = try await repository.getItems(ids: [escova.id])
        
        #expect(resultado.count == 1)
        #expect(resultado.first?.name == "escova")

    }
    
    
    

}

