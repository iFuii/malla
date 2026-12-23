//
//  TripItemEntitiesTests.swift
//  MallaTests
//
//  Created by Leonardo Gonçalves da Silva on 08/12/26.
//

import Foundation
import Testing
@testable import Malla

/// Unit tests for ``Items``, ``TripItemModel``, and trip-item error types.
@Suite("TripItem Entities, Models & Errors")
@MainActor
struct TripItemEntitiesTests {

    // MARK: - Items Entity

    @Test("Items initializes with expected defaults and explicit values")
    func itemsInitialization() {
        let defaultItem = Items(name: "Escova", quantity: 1, isEssencial: false)
        #expect(defaultItem.name == "Escova")
        #expect(defaultItem.quantity == 1)
        #expect(defaultItem.size == nil)
        #expect(defaultItem.isEssencial == false)
        #expect(defaultItem.isChecked == false)
        #expect(defaultItem.isReturn == false)
        #expect(defaultItem.isCustom == false)
        #expect(defaultItem.isQuantityEdited == false)
        #expect(defaultItem.luggageID == nil)
        #expect(defaultItem.tripID == nil)

        let id = UUID()
        let luggageID = UUID()
        let tripID = UUID()
        let fullItem = Items(
            id: id,
            name: "Casaco",
            quantity: 2,
            size: 3.5,
            isEssencial: true,
            isChecked: true,
            isReturn: true,
            isCustom: true,
            luggageID: luggageID,
            tripID: tripID
        )
        #expect(fullItem.id == id)
        #expect(fullItem.name == "Casaco")
        #expect(fullItem.quantity == 2)
        #expect(fullItem.size == 3.5)
        #expect(fullItem.isEssencial == true)
        #expect(fullItem.isChecked == true)
        #expect(fullItem.isReturn == true)
        #expect(fullItem.isCustom == true)
        #expect(fullItem.luggageID == luggageID)
        #expect(fullItem.tripID == tripID)
    }

    @Test("Items conforms to Equatable comparing all fields")
    func itemsEquatable() {
        let id = UUID()
        let first = Items(id: id, name: "Meia", quantity: 3, size: 0.5, isEssencial: false)
        let identical = Items(id: id, name: "Meia", quantity: 3, size: 0.5, isEssencial: false)
        let differentQuantity = Items(id: id, name: "Meia", quantity: 4, size: 0.5, isEssencial: false)
        let differentID = Items(id: UUID(), name: "Meia", quantity: 3, size: 0.5, isEssencial: false)

        #expect(first == identical)
        #expect(first != differentQuantity)
        #expect(first != differentID)
    }

    // MARK: - ItemResponse DTO

    @Test("ItemResponse stores all provided properties")
    func itemResponseDTO() {
        let itemID = UUID()
        let itemResponse = ItemResponse(
            id: itemID,
            name: "Carregador",
            quantity: 1,
            size: 0.25,
            isInLuggage: true,
            isEssencial: true
        )
        #expect(itemResponse.id == itemID)
        #expect(itemResponse.isInLuggage == true)
        #expect(itemResponse.isEssencial == true)
    }

    // MARK: - SwiftData Models

    @Test("TripItemModel initializes with expected defaults")
    func tripItemModelDefaults() {
        let id = UUID()
        let model = TripItemModel(id: id, name: "Escova")

        #expect(model.id == id)
        #expect(model.name == "Escova")
        #expect(model.quantity == 1)
        #expect(model.size == nil)
        #expect(model.isEssencial == false)
        #expect(model.isQuantityEdited == nil)
        #expect(model.trip == nil)
        #expect(model.tripID == nil)
        #expect(model.luggage == nil)
    }

    @Test("Mapping preserves catalog identity and all three quantity states", arguments: [nil, false, true] as [Bool?])
    func mapEditHistory(edited: Bool?) {
        let item = Items(name: "Meias", quantity: 3, isQuantityEdited: edited, catalogID: "socks")
        let model = TripItemMapper.toModel(item)
        #expect(model.isQuantityEdited == edited)
        #expect(TripItemMapper.toEntity(model) == item)
    }

    // MARK: - ItemsUseCaseError

    @Test("ItemsUseCaseError provides error descriptions for domain error cases")
    func itemsUseCaseErrorDescriptions() {
        #expect(ItemsUseCaseError.emptyName.errorDescription == "O nome do item não pode ficar vazio.")
        #expect(ItemsUseCaseError.invalidQuantity.errorDescription == "A quantidade deve ser maior que zero.")
        #expect(ItemsUseCaseError.emptyLuggage.errorDescription == "Bagagem não encontrada.")
        #expect(ItemsUseCaseError.emptyTrip.errorDescription == "Viagem não encontrada.")
        #expect(ItemsUseCaseError.notFound.errorDescription == "Item ou bagagem não encontrado.")
        #expect(ItemsUseCaseError.emptyIds.errorDescription == "Selecione ao menos um item.")
    }
}
