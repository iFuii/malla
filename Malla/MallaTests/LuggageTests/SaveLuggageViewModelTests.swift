//
//  SaveLuggageViewModelTests.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 06/12/26.
//
import Testing
import Foundation
@testable import Malla

/// Unit tests for ``SaveLuggageViewModel`` covering creation, editing, validation, and alerts.
@Suite("SaveLuggageViewModel")
@MainActor
struct SaveLuggageViewModelTests {
    private let repository = MockLuggageRepository()

    private func makeViewModel(existingItem: Luggage? = nil, luggageID: UUID? = nil) -> SaveLuggageViewModel {
        let create = CreateLuggageUseCase(luggageRepository: repository)
        let update = UpdateLuggageUseCase(luggageRepository: repository)
        let get = GetLuggageUseCase(luggageRepository: repository)
        return SaveLuggageViewModel(update: update, create: create, existingItem: existingItem,
                                    luggageID: luggageID, get: get)
    }

    // MARK: form state

    @Test("It should use the right screen title, submit button title, and mode")
    func titleAndMode() {
        let creating = makeViewModel()
        #expect(creating.isEditing == false)
        #expect(creating.screenTitle == "Nova Bagagem")
        #expect(creating.submitButtonTitle == "Salvar Bagagem")
        #expect(creating.state == .ready)

        let existing = Luggage(id: UUID(), name: "Small Luggage", liters: .s, occupation: 2.0)
        let editing = makeViewModel(existingItem: existing)
        #expect(editing.isEditing)
        #expect(editing.screenTitle == "Editar Bagagem")
        #expect(editing.submitButtonTitle == "Salvar Alterações")
        #expect(editing.state == .ready)
    }

    @Test("It should only be valid and submittable when the name is not empty")
    func isValidAndCanSubmitDependOnName() {
        let viewModel = makeViewModel()
        #expect(viewModel.isValid == false)
        #expect(viewModel.canSubmit == false)

        viewModel.name = "   "
        #expect(viewModel.isValid == false)
        #expect(viewModel.canSubmit == false)

        viewModel.name = "Mala Grande"
        #expect(viewModel.isValid)
        #expect(viewModel.canSubmit)
        #expect(viewModel.nameErrorMessage == nil)
        #expect(viewModel.hasNameError == false)
    }

    @Test("It should accept valid names with accents, cedilla, numbers, and spaces without stripping characters")
    func validNameWithAccentsAndNumbersSavesIntact() async throws {
        let viewModel = makeViewModel()
        viewModel.name = "  Mala de Viagem 1  "
        viewModel.liters = .l

        #expect(viewModel.isValid)
        #expect(viewModel.canSubmit)
        #expect(viewModel.nameErrorMessage == nil)
        #expect(viewModel.hasNameError == false)

        let saved = await viewModel.save()
        #expect(saved)
        #expect(viewModel.showError == false)

        let persisted = try #require(repository.addedLuggages.first)
        #expect(persisted.name == "Mala de Viagem 1")

        let accentedViewModel = makeViewModel()
        accentedViewModel.name = "Mochila Média Ação 2"
        #expect(accentedViewModel.isValid)
        #expect(accentedViewModel.nameErrorMessage == nil)
        #expect(await accentedViewModel.save())
        #expect(repository.addedLuggages.last?.name == "Mochila Média Ação 2")
    }

    @Test(
        "It should expose inline error, block save, and show invalid-name alert for emojis",
        arguments: ["Mala 🧳", "✈️ Viagem", "Mala 👨‍👩‍👧‍👦", "Mala 1️⃣", "🧳"]
    )
    func invalidEmojiNameBlocksSaveAndExposesFeedback(invalidName: String) async {
        let viewModel = makeViewModel()
        viewModel.name = invalidName

        #expect(viewModel.isValid == false)
        #expect(viewModel.canSubmit)
        #expect(viewModel.hasNameError)
        #expect(viewModel.nameErrorMessage == "O nome da mala não pode conter emojis ou caracteres especiais.")

        let saved = await viewModel.save()

        #expect(saved == false)
        #expect(viewModel.showError)
        #expect(viewModel.errorAlertTitle == "Nome inválido")
        #expect(viewModel.errorMessage == "O nome da mala não pode conter emojis ou caracteres especiais.")
        #expect(viewModel.showSuccess == false)
        #expect(repository.addedLuggages.isEmpty)
    }

    @Test(
        "It should expose inline error, block save, and show invalid-name alert for special characters",
        arguments: ["Mala@1", "Mala#2", "Mala!", "Mala?", "Mala$", "Mala%", "Mala-1", "Mala_1", "Mala/1"]
    )
    func invalidSpecialCharacterNameBlocksSaveAndExposesFeedback(invalidName: String) async throws {
        let original = Luggage(id: UUID(), name: "Mala Original", liters: .m, occupation: 2.0)
        try await repository.add(original)
        let viewModel = makeViewModel(existingItem: original)
        viewModel.name = invalidName

        #expect(viewModel.isValid == false)
        #expect(viewModel.canSubmit)
        #expect(viewModel.hasNameError)
        #expect(viewModel.nameErrorMessage == "O nome da mala não pode conter emojis ou caracteres especiais.")

        let saved = await viewModel.save()

        #expect(saved == false)
        #expect(viewModel.showError)
        #expect(viewModel.errorAlertTitle == "Nome inválido")
        #expect(viewModel.errorMessage == "O nome da mala não pode conter emojis ou caracteres especiais.")
        #expect(viewModel.showSuccess == false)
        let persisted = try #require(await repository.getLuggage(id: original.id))
        #expect(persisted.name == "Mala Original")
    }

    @Test("It should clear inline error and allow saving once invalid characters are removed")
    func recoveringFromInvalidNameClearsError() async {
        let viewModel = makeViewModel()
        viewModel.name = "Mala@1"
        #expect(viewModel.hasNameError)
        #expect(viewModel.isValid == false)
        #expect(viewModel.canSubmit)
        #expect(await viewModel.save() == false)
        #expect(viewModel.showError)
        #expect(viewModel.errorAlertTitle == "Nome inválido")

        viewModel.name = "Mala 1"
        #expect(viewModel.hasNameError == false)
        #expect(viewModel.nameErrorMessage == nil)
        #expect(viewModel.isValid)
        #expect(viewModel.canSubmit)
        #expect(await viewModel.save())
        #expect(viewModel.showError == false)
        #expect(viewModel.errorAlertTitle == "Algo deu errado")
    }

    @Test("It should translate LuggageError.invalidCharacters if thrown by the create use case")
    func saveTranslatesInvalidCharactersErrorFromUseCase() async {
        repository.errorToThrow = LuggageError.invalidCharacters
        let viewModel = makeViewModel()
        viewModel.name = "Mala 1"

        let saved = await viewModel.save()

        #expect(saved == false)
        #expect(viewModel.showError)
        #expect(viewModel.errorAlertTitle == "Nome inválido")
        #expect(viewModel.errorMessage == "O nome da mala não pode conter emojis ou caracteres especiais.")
    }

    // MARK: save()

    @Test("It should create a new luggage and sanitize occupation")
    func createSucess() async throws {
        let viewModel = makeViewModel()
        viewModel.name = "Small Luggage"
        viewModel.liters = .s
        viewModel.occupation = "2dasbdashdbashjdba44"

        let saved = await viewModel.save()

        #expect(saved)
        #expect(viewModel.showSuccess)
        #expect(viewModel.successMessage == "Bagagem criada com sucesso")

        let result = try #require(repository.addedLuggages.first)
        #expect(result.name == "Small Luggage")
        #expect(result.liters == .s)
        #expect(result.occupation == 244.0)
    }

    @Test("It should update a luggage and sanitize occupation")
    func updateSucess() async throws {
        let original = Luggage(id: UUID(), name: "Small Luggage", liters: .s, occupation: 2.0)
        try await repository.add(original)
        let viewModel = makeViewModel(existingItem: original)
        viewModel.name = "Bigger Luggage"
        viewModel.liters = .xl
        viewModel.occupation = "3dasbdashdbashjdba.2dasdasdasdas2"

        let saved = await viewModel.save()

        #expect(saved)
        #expect(viewModel.showSuccess)
        #expect(viewModel.successMessage == "Bagagem atualizada com sucesso")

        let updated = try #require(await repository.getLuggage(id: original.id))
        #expect(updated.id == original.id)
        #expect(updated.name == "Bigger Luggage")
        #expect(updated.liters == .xl)
        #expect(updated.occupation == 3.22)
    }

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

    @Test("It should show the error alert, and no success, when the name is empty")
    func saveWithEmptyNameFails() async {
        let viewModel = makeViewModel()
        viewModel.name = "   "
        viewModel.occupation = "2"

        let saved = await viewModel.save()

        #expect(saved == false)
        #expect(viewModel.showError)
        #expect(viewModel.errorAlertTitle == "Algo deu errado")
        #expect(viewModel.errorMessage == "Preencha o nome da sua bagagem")
        #expect(viewModel.showSuccess == false)
        #expect(repository.addedLuggages.isEmpty)
    }

    @Test("It should show the invalid occupation error message when occupation is zero or invalid")
    func saveWithInvalidOccupationFails() async {
        let viewModel = makeViewModel()
        viewModel.name = "Mala Pequena"
        viewModel.occupation = "0"

        let saved = await viewModel.save()

        #expect(saved == false)
        #expect(viewModel.showError)
        #expect(viewModel.errorAlertTitle == "Algo deu errado")
        #expect(viewModel.errorMessage == "Preencha uma ocupação válida para a sua bagagem")
        #expect(viewModel.showSuccess == false)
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
