//
//  SaveLuggageViewModelTests.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 06/12/26.
//
import Testing
import Foundation
@testable import Malla

struct SaveLuggageViewModelTests {
    private let repository = MockLuggageRepository()

    private func makeViewModel(existingItem: Luggage? = nil, luggageID: UUID? = nil) -> SaveLuggageViewModel {
        let create = CreateLuggageUseCase(luggageRepository: repository)
        let update = UpdateLuggageUseCase(luggageRepository: repository)
        let get = GetLuggageUseCase(luggageRepository: repository)
        return SaveLuggageViewModel(update: update, create: create, existingItem: existingItem,
                                    luggageID: luggageID, get: get)
    }

    // MARK: saveLuggage / updateLuggage

    @Test("It should create a new luggage")
    func createSucess() async throws {
        let viewModel = makeViewModel()

        let savedID = await viewModel.saveLuggage("Small Luggage", .s, "2dasbdashdbashjdba44")
        let luggageID = try #require(savedID)
        #expect(viewModel.showSucess)

        let result = try #require(await repository.getLuggage(id: luggageID))

        #expect(result.name == "Small Luggage")
        #expect(result.liters == .s)
        #expect(result.occupation == 244.0)
    }

    @Test("It should be update a luggage")
    func updateSucess() async throws {
        let original = Luggage(id: UUID(), name: "Small Luggage", liters: .s, occupation: 2.0)
        try await repository.add(original)
        let viewModel = makeViewModel(existingItem: original)
        
        let updatedID = await viewModel.updateLuggage(original.id, "Bigger Luggage", .xl, "3dasbdashdbashjdba.2dasdasdasdas2")
        
        let updated = try #require(await repository.getLuggage(id: original.id))
        #expect(updated.id == updatedID)
        #expect(updated.name == "Bigger Luggage")
        #expect(updated.liters == .xl)
        #expect(updated.occupation == 3.22)
    }

    @Test("It should show the error alert, and no success, when the name is empty")
    func saveLuggageEmptyName() async {
        let viewModel = makeViewModel()

        let savedID = await viewModel.saveLuggage("   ", .s, "2")

        #expect(savedID == nil)
        #expect(viewModel.showError)
        #expect(viewModel.errorMessage == "Preencha o nome da sua bagagem")
        #expect(viewModel.showSucess == false)
    }

    // MARK: form state

    @Test("It should use the right screen title and mode")
    func titleAndMode() {
        let creating = makeViewModel()
        #expect(creating.isEditing == false)
        #expect(creating.screenTitle == "Nova Bagagem")
        #expect(creating.state == .ready)

        let existing = Luggage(id: UUID(), name: "Small Luggage", liters: .s, occupation: 2.0)
        let editing = makeViewModel(existingItem: existing)
        #expect(editing.isEditing)
        #expect(editing.screenTitle == "Editar Bagagem")
        #expect(editing.state == .ready)
    }

    @Test("It should only be valid when the name is not empty")
    func isValidDependsOnName() {
        let viewModel = makeViewModel()
        #expect(viewModel.isValid == false)

        viewModel.name = "   "
        #expect(viewModel.isValid == false)

        viewModel.name = "Mala Grande"
        #expect(viewModel.isValid)
    }

    // MARK: save()

    @Test("It should create a luggage from the form fields, including its type")
    func saveCreatesFromForm() async throws {
        let viewModel = makeViewModel()
        viewModel.name = "Mochila Azul"
        viewModel.liters = .m
        viewModel.type = .mochila

        let saved = await viewModel.save()

        #expect(saved)
        #expect(viewModel.errorMessage.isEmpty)
        let result = try #require(repository.addedLuggages.first)
        #expect(repository.addedLuggages.count == 1)
        #expect(result.name == "Mochila Azul")
        #expect(result.liters == .m)
        #expect(result.type == .mochila)
        #expect(result.occupation == SaveLuggageViewModel.defaultOccupation)
    }

    @Test("It should not save and should set an error message when the name is empty")
    func saveWithEmptyNameFails() async {
        let viewModel = makeViewModel()
        viewModel.name = "   "

        let saved = await viewModel.save()

        #expect(saved == false)
        #expect(!viewModel.errorMessage.isEmpty)
        #expect(repository.addedLuggages.isEmpty)
    }

    @Test("It should update the luggage keeping its occupation when editing")
    func saveUpdatesExisting() async throws {
        let original = Luggage(id: UUID(), name: "Small Luggage", liters: .s, occupation: 2.0)
        try await repository.add(original)
        let viewModel = makeViewModel(existingItem: original)
        viewModel.name = "Bolsa Grande"
        viewModel.liters = .xl
        viewModel.type = .bolsa

        let saved = await viewModel.save()

        #expect(saved)
        let updated = try #require(await repository.getLuggage(id: original.id))
        #expect(repository.addedLuggages.count == 1)
        #expect(updated.name == "Bolsa Grande")
        #expect(updated.liters == .xl)
        #expect(updated.type == .bolsa)
        #expect(updated.occupation == 2.0)
    }

    // MARK: load()

    @Test("It should load an existing luggage by id")
    func loadExistingLuggage() async throws {
        let original = Luggage(id: UUID(), name: "Mochila Azul", liters: .m, occupation: 3.0, type: .mochila)
        try await repository.add(original)
        let viewModel = makeViewModel(luggageID: original.id)
        #expect(viewModel.state == .loading)

        await viewModel.load()

        #expect(viewModel.state == .ready)
        #expect(viewModel.isEditing)
        #expect(viewModel.name == "Mochila Azul")
        #expect(viewModel.liters == .m)
        #expect(viewModel.type == .mochila)
    }

    @Test("It should be not found when the luggage id does not exist")
    func loadNotFound() async {
        let viewModel = makeViewModel(luggageID: UUID())

        await viewModel.load()

        #expect(viewModel.state == .notFound)
    }
}
