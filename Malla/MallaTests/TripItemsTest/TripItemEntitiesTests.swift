//
//  TripItemEntitiesTests.swift
//  MallaTests
//
//  Created by Leonardo Gonçalves da Silva on 08/12/26.
//

import Foundation
import Testing
@testable import Malla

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
        #expect(defaultItem.luggageID == nil)

        let id = UUID()
        let luggageID = UUID()
        let fullItem = Items(
            id: id,
            name: "Casaco",
            quantity: 2,
            size: 3.5,
            isEssencial: true,
            isChecked: true,
            isReturn: true,
            isCustom: true,
            luggageID: luggageID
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

    // MARK: - LuggageItems Entity & DTOs

    @Test("LuggageItems and response DTOs store all provided properties")
    func luggageItemsAndDTOs() {
        let itemID = UUID()
        let luggageID = UUID()

        let luggageItem = LuggageItems(
            id: itemID,
            name: "Carregador",
            quantity: 1,
            size: 0.25,
            isInLugagge: true,
            isEssencial: true
        )
        #expect(luggageItem.id == itemID)
        #expect(luggageItem.name == "Carregador")
        #expect(luggageItem.quantity == 1)
        #expect(luggageItem.size == 0.25)
        #expect(luggageItem.isInLugagge == true)
        #expect(luggageItem.isEssencial == true)

        let updateResponse = UpdateLuggageItemsResponse(
            lugaggeID: luggageID,
            items: [luggageItem]
        )
        #expect(updateResponse.lugaggeID == luggageID)
        #expect(updateResponse.items.count == 1)
        #expect(updateResponse.items.first?.id == itemID)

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

    @Test("ItemModel initializes with default size zero and explicit values")
    func itemModelInitialization() {
        let defaultSizeModel = ItemModel(name: "Passaporte", quantity: 1, isEssencial: true)
        #expect(defaultSizeModel.name == "Passaporte")
        #expect(defaultSizeModel.quantity == 1)
        #expect(defaultSizeModel.size == 0)
        #expect(defaultSizeModel.isEssencial == true)

        let customModel = ItemModel(name: "Tênis", quantity: 2, size: 4.0, isEssencial: false)
        #expect(customModel.size == 4.0)
        #expect(customModel.quantity == 2)
        #expect(customModel.isEssencial == false)
    }

    @Test("TripItemModel initializes with expected defaults")
    func tripItemModelDefaults() {
        let id = UUID()
        let model = TripItemModel(id: id, name: "Escova")

        #expect(model.id == id)
        #expect(model.name == "Escova")
        #expect(model.quantity == 1)
        #expect(model.size == nil)
        #expect(model.isEssencial == false)
        #expect(model.trip == nil)
        #expect(model.luggage == nil)
    }

    @Test("TripItemModel(copying:) copies all properties from ItemModel template")
    func tripItemModelCopyingTemplate() {
        let template = ItemModel(
            name: "Remédio",
            quantity: 3,
            size: 0.4,
            isEssencial: true
        )

        let copied = TripItemModel(copying: template)

        #expect(copied.id == template.id)
        #expect(copied.name == "Remédio")
        #expect(copied.quantity == 3)
        #expect(copied.size == 0.4)
        #expect(copied.isEssencial == true)
    }

    // MARK: - ItemsUseCaseError

    @Test("ItemsUseCaseError provides error descriptions for domain error cases")
    func itemsUseCaseErrorDescriptions() {
        #expect(ItemsUseCaseError.emptyName.errorDescription == "O nome do item não pode ficar vazio.")
        #expect(ItemsUseCaseError.invalidQuantity.errorDescription == "A quantidade deve ser maior que zero.")
        #expect(ItemsUseCaseError.emptyLuggage.errorDescription == "bagagem não encontrada")
        #expect(ItemsUseCaseError.emptyTrip.errorDescription == "viagem não encontra")
        #expect(ItemsUseCaseError.notFound.errorDescription != nil)
        #expect(ItemsUseCaseError.emptyIds.errorDescription == "espero reseber um id")
    }
}
