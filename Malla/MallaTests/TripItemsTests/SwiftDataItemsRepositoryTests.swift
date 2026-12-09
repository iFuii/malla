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

/// Integration tests for ``SwiftDataTripItemsRepository`` covering CRUD, bridging, and outbound close.
@Suite("SwiftDataTripItemsRepository")
@MainActor
struct SwiftDataItemsRepositoryTests {
    private let mock = TripItemMock()

    // MARK: - create

    @Test("create persists all item fields and links the item to its luggage")
    func createPersistsAllFieldsAndRelationships() async throws {
        let (repository, container) = try mock.makeSUT()
        let trip = try mock.seedTrip(in: container)
        let luggageID = try mock.seedLuggage(in: container, name: "Mala Principal", trip: trip)
        let item = mock.makeItem(
            name: "Pasta de dentes",
            quantity: 2,
            size: 0.35,
            isEssencial: true
        )

        try await repository.create(item, luggage: luggageID)

        let resultado = try await repository.getItems(ids: [item.id])
        let fetched = try #require(resultado.first)
        #expect(resultado.count == 1)
        #expect(fetched.id == item.id)
        #expect(fetched.name == "Pasta de dentes")
        #expect(fetched.quantity == 2)
        #expect(fetched.size == 0.35)
        #expect(fetched.isEssencial == true)

        let persistedModel = try #require(try mock.fetchItemModel(id: item.id, in: container))
        #expect(persistedModel.luggage?.id == luggageID)
        #expect(persistedModel.trip?.id == trip.id)

        let persistedLuggage = try mock.fetchLuggage(id: luggageID, in: container)
        #expect(persistedLuggage.items?.map(\.id).contains(item.id) == true)
    }

    @Test("create persists item with optional nil size and non-essential flag")
    func createPersistsNilSizeAndNonEssential() async throws {
        let (repository, container) = try mock.makeSUT()
        let luggageID = try mock.seedLuggage(in: container)
        let item = mock.makeItem(
            name: "Carregador",
            quantity: 1,
            size: nil,
            isEssencial: false
        )

        try await repository.create(item, luggage: luggageID)

        let fetched = try #require(try await repository.getItems(ids: [item.id]).first)
        #expect(fetched.name == "Carregador")
        #expect(fetched.quantity == 1)
        #expect(fetched.size == nil)
        #expect(fetched.isEssencial == false)

        let persistedModel = try #require(try mock.fetchItemModel(id: item.id, in: container))
        #expect(persistedModel.trip == nil)
    }

    @Test("create supports multiple items across different luggages")
    func createMultipleItemsAcrossLuggages() async throws {
        let (repository, container) = try mock.makeSUT()
        let luggageA = try mock.seedLuggage(in: container, name: "Mala A")
        let luggageB = try mock.seedLuggage(in: container, name: "Mala B")

        let itemA1 = mock.makeItem(name: "Camiseta", quantity: 3)
        let itemA2 = mock.makeItem(name: "Meia", quantity: 4)
        let itemB1 = mock.makeItem(name: "Notebook", quantity: 1, isEssencial: true)

        try await repository.create(itemA1, luggage: luggageA)
        try await repository.create(itemA2, luggage: luggageA)
        try await repository.create(itemB1, luggage: luggageB)

        let persistedA = try mock.fetchLuggage(id: luggageA, in: container)
        let persistedB = try mock.fetchLuggage(id: luggageB, in: container)

        #expect(Set(persistedA.items?.map(\.id) ?? []) == Set([itemA1.id, itemA2.id]))
        #expect(persistedB.items?.map(\.id) == [itemB1.id])
    }

    @Test("create throws notFound when luggage does not exist and leaves no orphan item")
    func createThrowsWhenLuggageMissing() async throws {
        let (repository, container) = try mock.makeSUT()

        await #expect(throws: ItemsUseCaseError.notFound) {
            try await repository.create(mock.makeItem(), luggage: UUID())
        }

        let persistedItems = try mock.fetchAllItemModels(in: container)
        #expect(persistedItems.isEmpty)
    }

    // MARK: - getItems

    @Test("getItems returns only the requested IDs with all fields preserved")
    func fetchesOnlyRequestedIDs() async throws {
        let (repository, container) = try mock.makeSUT()
        let luggageID = try mock.seedLuggage(in: container)

        let escova = try mock.seedItem(
            in: container,
            luggageID: luggageID,
            name: "Escova",
            quantity: 2,
            size: 0.2,
            isEssencial: true
        )
        _ = try mock.seedItem(in: container, luggageID: luggageID, name: "Toalha")

        let resultado = try await repository.getItems(ids: [escova.id])

        #expect(resultado.count == 1)
        #expect(resultado.first?.id == escova.id)
        #expect(resultado.first?.name == "Escova")
        #expect(resultado.first?.quantity == 2)
        #expect(resultado.first?.size == 0.2)
        #expect(resultado.first?.isEssencial == true)
    }

    @Test("getItems returns all matching items when multiple IDs are requested")
    func fetchesMultipleRequestedIDs() async throws {
        let (repository, container) = try mock.makeSUT()
        let luggageID = try mock.seedLuggage(in: container)

        let a = try mock.seedItem(in: container, luggageID: luggageID, name: "Camiseta")
        let b = try mock.seedItem(in: container, luggageID: luggageID, name: "Calça")
        _ = try mock.seedItem(in: container, luggageID: luggageID, name: "Tênis")

        let resultado = try await repository.getItems(ids: [a.id, b.id])

        #expect(resultado.count == 2)
        #expect(Set(resultado.map(\.id)) == Set([a.id, b.id]))
    }

    @Test("getItems returns empty array when ids list is empty")
    func getItemsReturnsEmptyForEmptyIDs() async throws {
        let (repository, container) = try mock.makeSUT()
        let luggageID = try mock.seedLuggage(in: container)
        _ = try mock.seedItem(in: container, luggageID: luggageID, name: "Escova")

        let resultado = try await repository.getItems(ids: [])

        #expect(resultado.isEmpty)
    }

    @Test("getItems returns empty array when none of the requested IDs exist")
    func getItemsReturnsEmptyForUnknownIDs() async throws {
        let (repository, container) = try mock.makeSUT()
        let luggageID = try mock.seedLuggage(in: container)
        _ = try mock.seedItem(in: container, luggageID: luggageID, name: "Escova")

        let resultado = try await repository.getItems(ids: [UUID(), UUID()])

        #expect(resultado.isEmpty)
    }

    @Test("getItems ignores unknown IDs when mixed with existing IDs")
    func getItemsFiltersOutUnknownIDs() async throws {
        let (repository, container) = try mock.makeSUT()
        let luggageID = try mock.seedLuggage(in: container)
        let escova = try mock.seedItem(in: container, luggageID: luggageID, name: "Escova")

        let resultado = try await repository.getItems(ids: [escova.id, UUID()])

        #expect(resultado.count == 1)
        #expect(resultado.first?.id == escova.id)
    }

    // MARK: - delete

    @Test("delete removes single and multiple items in batch while keeping remaining ones")
    func deletesBatch() async throws {
        let (repository, container) = try mock.makeSUT()

        let luggageID = try mock.seedLuggage(in: container)
        let a = try mock.seedItem(in: container, luggageID: luggageID, name: "A")
        let b = try mock.seedItem(in: container, luggageID: luggageID, name: "B")
        let c = try mock.seedItem(in: container, luggageID: luggageID, name: "C")

        try await repository.delete(item: [a.id], luggage: luggageID)

        var restantes = try await repository.getItems(ids: [a.id, b.id, c.id])
        #expect(Set(restantes.map(\.name)) == Set(["B", "C"]))

        try await repository.delete(item: [b.id, c.id], luggage: luggageID)

        restantes = try await repository.getItems(ids: [b.id, c.id])
        #expect(restantes.isEmpty)
    }

    @Test("delete does not remove items belonging to a different luggage")
    func deleteDoesNotAffectOtherLuggageItems() async throws {
        let (repository, container) = try mock.makeSUT()
        let luggageA = try mock.seedLuggage(in: container, name: "Mala A")
        let luggageB = try mock.seedLuggage(in: container, name: "Mala B")

        let itemA = try mock.seedItem(in: container, luggageID: luggageA, name: "Item A")
        let itemB = try mock.seedItem(in: container, luggageID: luggageB, name: "Item B")

        try await repository.delete(item: [itemA.id, itemB.id], luggage: luggageA)

        let remainingA = try await repository.getItems(ids: [itemA.id])
        let remainingB = try await repository.getItems(ids: [itemB.id])
        #expect(remainingA.isEmpty)
        #expect(remainingB.count == 1)
        #expect(remainingB.first?.id == itemB.id)
    }

    @Test("delete throws emptyIds when ids array is empty")
    func deletesBatchIsEmpty() async throws {
        let (repository, container) = try mock.makeSUT()
        let luggageID = try mock.seedLuggage(in: container)

        await #expect(throws: ItemsUseCaseError.emptyIds) {
            try await repository.delete(item: [], luggage: luggageID)
        }
    }

    @Test("delete throws notFound when luggage does not exist")
    func deleteThrowsWhenLuggageMissing() async throws {
        let (repository, _) = try mock.makeSUT()

        await #expect(throws: ItemsUseCaseError.notFound) {
            try await repository.delete(item: [UUID()], luggage: UUID())
        }
    }

    @Test("delete throws emptyLuggage when luggage has no items")
    func deleteThrowsWhenLuggageIsEmpty() async throws {
        let (repository, container) = try mock.makeSUT()
        let luggageID = try mock.seedLuggage(in: container)

        await #expect(throws: ItemsUseCaseError.emptyLuggage) {
            try await repository.delete(item: [UUID()], luggage: luggageID)
        }
    }

    @Test("delete with unknown item IDs on a non-empty luggage leaves existing items intact")
    func deleteWithUnknownIDsPreservesExistingItems() async throws {
        let (repository, container) = try mock.makeSUT()
        let luggageID = try mock.seedLuggage(in: container)
        let existing = try mock.seedItem(in: container, luggageID: luggageID, name: "Passaporte")

        try await repository.delete(item: [UUID()], luggage: luggageID)

        let remaining = try await repository.getItems(ids: [existing.id])
        #expect(remaining.count == 1)
        #expect(remaining.first?.name == "Passaporte")
    }

    // MARK: - updateQuantity

    @Test("updateQuantity changes only quantity and preserves all other fields and items")
    func updatesQuantity() async throws {
        let (repository, container) = try mock.makeSUT()

        let luggageID = try mock.seedLuggage(in: container)
        let target = try mock.seedItem(
            in: container,
            luggageID: luggageID,
            name: "Camisa",
            quantity: 1,
            size: 1.5,
            isEssencial: true
        )
        let other = try mock.seedItem(
            in: container,
            luggageID: luggageID,
            name: "Sapato",
            quantity: 2
        )

        try await repository.updateQuantity(id: target.id, quantity: 5)

        let updatedTarget = try #require(try await repository.getItems(ids: [target.id]).first)
        #expect(updatedTarget.quantity == 5)
        #expect(updatedTarget.name == "Camisa")
        #expect(updatedTarget.size == 1.5)
        #expect(updatedTarget.isEssencial == true)

        let unchangedOther = try #require(try await repository.getItems(ids: [other.id]).first)
        #expect(unchangedOther.quantity == 2)
    }

    @Test("updateQuantity throws notFound when item ID does not exist")
    func updatesQuantityInvalid() async throws {
        let (repository, _) = try mock.makeSUT()

        await #expect(throws: ItemsUseCaseError.notFound) {
            try await repository.updateQuantity(id: UUID(), quantity: 3)
        }
    }

    // MARK: - updateChecked

    @Test("updateChecked toggles isChecked without altering other fields")
    func updateCheckedPersistsState() async throws {
        let (repository, container) = try mock.makeSUT()
        let luggageID = try mock.seedLuggage(in: container)
        let item = try mock.seedItem(
            in: container,
            luggageID: luggageID,
            name: "Documento",
            quantity: 1,
            size: 0.2,
            isEssencial: true,
            isChecked: false
        )

        try await repository.updateChecked(id: item.id, isChecked: true)
        var fetched = try #require(try await repository.getItems(ids: [item.id]).first)
        #expect(fetched.isChecked == true)
        #expect(fetched.name == "Documento")
        #expect(fetched.quantity == 1)

        try await repository.updateChecked(id: item.id, isChecked: false)
        fetched = try #require(try await repository.getItems(ids: [item.id]).first)
        #expect(fetched.isChecked == false)
    }

    @Test("updateChecked throws notFound when item ID does not exist")
    func updateCheckedMissingItemThrows() async throws {
        let (repository, _) = try mock.makeSUT()

        await #expect(throws: ItemsUseCaseError.notFound) {
            try await repository.updateChecked(id: UUID(), isChecked: true)
        }
    }

    // MARK: - getItems(luggages:isReturn:)

    @Test("getItems(luggages:isReturn:) filters items by luggage IDs and leg")
    func getItemsFiltersByLuggagesAndLeg() async throws {
        let (repository, container) = try mock.makeSUT()
        let luggageA = try mock.seedLuggage(in: container, name: "Mala A")
        let luggageB = try mock.seedLuggage(in: container, name: "Mala B")
        let luggageC = try mock.seedLuggage(in: container, name: "Mala C")

        let outboundA = try mock.seedItem(in: container, luggageID: luggageA, name: "Camiseta", isReturn: false, isCustom: false)
        let returnA = try mock.seedItem(in: container, luggageID: luggageA, name: "Camiseta Volta", isReturn: true, isCustom: true)
        let outboundB = try mock.seedItem(in: container, luggageID: luggageB, name: "Chinelo", isReturn: false)
        _ = try mock.seedItem(in: container, luggageID: luggageC, name: "Casaco", isReturn: false)

        let outbound = try await repository.getItems(luggages: [luggageA, luggageB], isReturn: false)
        #expect(Set(outbound.map(\.id)) == Set([outboundA.id, outboundB.id]))
        #expect(outbound.allSatisfy { !$0.isReturn })

        let returning = try await repository.getItems(luggages: [luggageA, luggageB], isReturn: true)
        #expect(returning.map(\.id) == [returnA.id])
        #expect(returning.first?.isCustom == true)
        #expect(returning.first?.luggageID == luggageA)

        let empty = try await repository.getItems(luggages: [], isReturn: false)
        #expect(empty.isEmpty)
    }

    // MARK: - closeOutbound

    @Test("closeOutbound copies outbound items as unchecked return items and is idempotent")
    func closeOutboundCopiesAndIsIdempotent() async throws {
        let (repository, container) = try mock.makeSUT()
        let trip = try mock.seedTrip(in: container)
        let luggageID = try mock.seedLuggage(in: container, name: "Mala Principal", trip: trip)

        _ = try mock.seedItem(
            in: container,
            luggageID: luggageID,
            name: "Camisetas",
            quantity: 4,
            size: 1.5,
            isEssencial: true,
            isChecked: true,
            isReturn: false,
            isCustom: false
        )
        _ = try mock.seedItem(
            in: container,
            luggageID: luggageID,
            name: "Violão",
            quantity: 1,
            size: nil,
            isEssencial: false,
            isChecked: true,
            isReturn: false,
            isCustom: true
        )

        try await repository.closeOutbound(luggages: [luggageID])

        let returnItems = try await repository.getItems(luggages: [luggageID], isReturn: true)
        #expect(returnItems.count == 2)
        #expect(returnItems.allSatisfy { $0.isReturn && !$0.isChecked && $0.luggageID == luggageID })
        let customCopy = try #require(returnItems.first(where: { $0.name == "Violão" }))
        #expect(customCopy.isCustom == true)
        let shirtCopy = try #require(returnItems.first(where: { $0.name == "Camisetas" }))
        #expect(shirtCopy.quantity == 4)
        #expect(shirtCopy.size == 1.5)
        #expect(shirtCopy.isEssencial == true)

        // Second call must be idempotent and not duplicate items
        try await repository.closeOutbound(luggages: [luggageID])
        let returnItemsAfterSecondCall = try await repository.getItems(luggages: [luggageID], isReturn: true)
        #expect(returnItemsAfterSecondCall.count == 2)
    }

    // MARK: - Registered LuggageModel bridging

    @Test("create persists both essential and non-essential items for a registered LuggageModel")
    func createPersistsEssentialAndNonEssentialForRegisteredLuggage() async throws {
        let (repository, container) = try mock.makeSUT()
        let luggageRepository = SwiftDataLuggageRepository(modelContainer: container)
        let registered = Luggage(id: UUID(), name: "Mala Principal", liters: .m, occupation: 0, type: .rodinhas)
        try await luggageRepository.add(registered)

        let essential = mock.makeItem(
            name: "Passaporte",
            quantity: 1,
            size: nil,
            isEssencial: true,
            isCustom: true,
            luggageID: registered.id
        )
        let regular = mock.makeItem(
            name: "Guarda-chuva",
            quantity: 2,
            size: nil,
            isEssencial: false,
            isCustom: true,
            luggageID: registered.id
        )

        try await repository.create(essential, luggage: registered.id)
        try await repository.create(regular, luggage: registered.id)

        let loaded = try await repository.getItems(luggages: [registered.id], isReturn: false)
        #expect(loaded.count == 2)

        let loadedEssential = try #require(loaded.first(where: { $0.id == essential.id }))
        #expect(loadedEssential.name == "Passaporte")
        #expect(loadedEssential.isEssencial == true)
        #expect(loadedEssential.isCustom == true)
        #expect(loadedEssential.luggageID == registered.id)

        let loadedRegular = try #require(loaded.first(where: { $0.id == regular.id }))
        #expect(loadedRegular.name == "Guarda-chuva")
        #expect(loadedRegular.quantity == 2)
        #expect(loadedRegular.isEssencial == false)
        #expect(loadedRegular.isCustom == true)
        #expect(loadedRegular.luggageID == registered.id)
    }

    @Test("delete throws emptyLuggage when registered LuggageModel exists with no items yet")
    func deleteThrowsEmptyLuggageForRegisteredLuggageWithoutItems() async throws {
        let (repository, container) = try mock.makeSUT()
        let registeredID = try mock.seedRegisteredLuggage(in: container)

        await #expect(throws: ItemsUseCaseError.emptyLuggage) {
            try await repository.delete(item: [UUID()], luggage: registeredID)
        }
    }

    // MARK: - Multi-trip isolation on shared registered LuggageModel

    @Test("items created for Trip A and Trip B on the same registered luggage stay strictly isolated")
    func multiTripItemsIsolatedOnSharedRegisteredLuggage() async throws {
        let (repository, container) = try mock.makeSUT()
        let tripA = try mock.seedTrip(in: container, name: "Viagem A")
        let tripB = try mock.seedTrip(in: container, name: "Viagem B")
        let sharedLuggageID = try mock.seedRegisteredLuggage(in: container, name: "Mala Compartilhada")

        let itemA = mock.makeItem(
            name: "Passaporte Trip A",
            quantity: 1,
            isEssencial: true,
            isCustom: true,
            luggageID: sharedLuggageID,
            tripID: tripA.id
        )
        let extraA = mock.makeItem(
            name: "Guarda-chuva Trip A",
            quantity: 2,
            isEssencial: false,
            isCustom: true,
            luggageID: sharedLuggageID,
            tripID: tripA.id
        )
        let itemB = mock.makeItem(
            name: "Protetor Trip B",
            quantity: 1,
            isEssencial: false,
            isCustom: false,
            luggageID: sharedLuggageID,
            tripID: tripB.id
        )
        let standaloneItem = mock.makeItem(
            name: "Item Avulso da Mala",
            quantity: 1,
            isEssencial: false,
            isCustom: true,
            luggageID: sharedLuggageID,
            tripID: nil
        )

        try await repository.create(itemA, luggage: sharedLuggageID)
        try await repository.create(extraA, luggage: sharedLuggageID)
        try await repository.create(itemB, luggage: sharedLuggageID)
        try await repository.create(standaloneItem, luggage: sharedLuggageID)

        let tripAItems = try await repository.getItems(luggages: [sharedLuggageID], tripID: tripA.id, isReturn: false)
        let tripBItems = try await repository.getItems(luggages: [sharedLuggageID], tripID: tripB.id, isReturn: false)
        let standaloneItems = try await repository.getItems(luggages: [sharedLuggageID], tripID: nil, isReturn: false)

        #expect(Set(tripAItems.map(\.id)) == Set([itemA.id, extraA.id]))
        #expect(tripAItems.allSatisfy { $0.tripID == tripA.id && $0.luggageID == sharedLuggageID })
        #expect(tripBItems.map(\.id) == [itemB.id])
        #expect(tripBItems.first?.tripID == tripB.id)
        #expect(standaloneItems.map(\.id) == [standaloneItem.id])
        #expect(standaloneItems.first?.tripID == nil)

        // Persisted models link both tripID and TripModel relationship
        let persistedA = try #require(try mock.fetchItemModel(id: itemA.id, in: container))
        let persistedB = try #require(try mock.fetchItemModel(id: itemB.id, in: container))
        #expect(persistedA.tripID == tripA.id)
        #expect(persistedA.trip?.id == tripA.id)
        #expect(persistedB.tripID == tripB.id)
        #expect(persistedB.trip?.id == tripB.id)
    }

    @Test("delete and closeOutbound on Trip A never mutate or leak into Trip B sharing the same luggage")
    func deleteAndCloseOutboundIsolatedAcrossTrips() async throws {
        let (repository, container) = try mock.makeSUT()
        let tripA = try mock.seedTrip(in: container, name: "Viagem A")
        let tripB = try mock.seedTrip(in: container, name: "Viagem B")
        let sharedLuggageID = try mock.seedRegisteredLuggage(in: container, name: "Mala Compartilhada")

        let itemA = mock.makeItem(
            name: "Camisetas",
            quantity: 3,
            isEssencial: true,
            luggageID: sharedLuggageID,
            tripID: tripA.id
        )
        let itemB = mock.makeItem(
            name: "Camisetas",
            quantity: 6,
            isEssencial: true,
            luggageID: sharedLuggageID,
            tripID: tripB.id
        )

        try await repository.create(itemA, luggage: sharedLuggageID)
        try await repository.create(itemB, luggage: sharedLuggageID)

        // Attempt to delete both IDs under Trip A scope: only Trip A's item is removed if deleted,
        // so first test closeOutbound on Trip A while both items exist.
        try await repository.updateChecked(id: itemA.id, isChecked: true)
        try await repository.updateQuantity(id: itemA.id, quantity: 4)
        try await repository.closeOutbound(luggages: [sharedLuggageID], tripID: tripA.id)

        let returnA = try await repository.getItems(luggages: [sharedLuggageID], tripID: tripA.id, isReturn: true)
        let returnB = try await repository.getItems(luggages: [sharedLuggageID], tripID: tripB.id, isReturn: true)
        let outboundB = try await repository.getItems(luggages: [sharedLuggageID], tripID: tripB.id, isReturn: false)

        #expect(returnA.count == 1)
        #expect(returnA.first?.quantity == 4)
        #expect(returnA.first?.isChecked == false)
        #expect(returnA.first?.tripID == tripA.id)

        // Trip B must NOT have any return items and its outbound item must be unchanged
        #expect(returnB.isEmpty)
        #expect(outboundB.count == 1)
        #expect(outboundB.first?.id == itemB.id)
        #expect(outboundB.first?.quantity == 6)
        #expect(outboundB.first?.isChecked == false)

        // Closing outbound for Trip B still works independently after Trip A already closed
        try await repository.closeOutbound(luggages: [sharedLuggageID], tripID: tripB.id)
        let returnBAfterClose = try await repository.getItems(luggages: [sharedLuggageID], tripID: tripB.id, isReturn: true)
        #expect(returnBAfterClose.count == 1)
        #expect(returnBAfterClose.first?.quantity == 6)
        #expect(returnBAfterClose.first?.tripID == tripB.id)

        // Deleting with Trip A scope cannot delete Trip B's item even if itemB.id is passed
        try await repository.delete(item: [itemA.id, itemB.id], luggage: sharedLuggageID, tripID: tripA.id)
        let remainingOutboundA = try await repository.getItems(luggages: [sharedLuggageID], tripID: tripA.id, isReturn: false)
        let remainingOutboundB = try await repository.getItems(luggages: [sharedLuggageID], tripID: tripB.id, isReturn: false)
        #expect(remainingOutboundA.isEmpty)
        #expect(remainingOutboundB.map(\.id) == [itemB.id])
    }
}
