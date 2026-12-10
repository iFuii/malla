//
//  TripLuggageViewModelTests.swift
//  MallaTests
//

import Foundation
import Testing
@testable import Malla

/// Unit tests for ``TripLuggageViewModel`` and trip luggage use cases.
@Suite("TripLuggageViewModel & Use Cases (#161)")
@MainActor
struct TripLuggageViewModelTests {

    // MARK: - Boundary Doubles

    private enum UnexpectedTestError: Error {
        case failed
    }

    private final class SpyCreateTripLuggage: CreateTripLuggageInputBoundary, @unchecked Sendable {
        private(set) var receivedRequests: [CreateTripLuggageRequest] = []
        var errorToThrow: (any Error)?

        func create(_ request: CreateTripLuggageRequest) async throws -> CreateTripLuggageResponse {
            receivedRequests.append(request)
            if let errorToThrow { throw errorToThrow }
            return CreateTripLuggageResponse(
                id: request.id,
                name: request.name,
                litersTotal: request.litersTotal,
                tripID: request.tripID,
                items: request.items
            )
        }
    }

    private final class SpyUpdateTripLuggage: UpdateTripLuggageInputBoundary, @unchecked Sendable {
        private(set) var receivedRequests: [UpdateTripLuggageRequest] = []
        var errorToThrow: (any Error)?

        func update(_ request: UpdateTripLuggageRequest) async throws -> UpdateTripLuggageResponse {
            receivedRequests.append(request)
            if let errorToThrow { throw errorToThrow }
            return UpdateTripLuggageResponse(
                id: request.id,
                name: request.name,
                litersTotal: request.litersTotal,
                tripID: request.tripID,
                items: request.items
            )
        }
    }

    private final class SpyDeleteTripLuggage: DeleteTripLuggageInputBoundary, @unchecked Sendable {
        private(set) var receivedRequests: [DeleteTripLuggageRequest] = []
        var errorToThrow: (any Error)?

        func delete(_ request: DeleteTripLuggageRequest) async throws {
            receivedRequests.append(request)
            if let errorToThrow { throw errorToThrow }
        }
    }

    private final class SpyGetTripLuggage: GetTripLuggageInputBoundary, @unchecked Sendable {
        private(set) var requestedIDs: [UUID] = []
        var luggageToReturn: TripLuggage?
        var errorToThrow: (any Error)?

        func get(id: UUID) async throws -> TripLuggage? {
            requestedIDs.append(id)
            if let errorToThrow { throw errorToThrow }
            return luggageToReturn
        }
    }

    private final class InMemoryTripLuggageRepository: TripLuggageRepository, @unchecked Sendable {
        var storage: [UUID: TripLuggage] = [:]
        var existingTripIDs: Set<UUID> = []
        private(set) var deletedIDBatches: [[UUID]] = []

        func add(_ luggage: TripLuggage) async throws {
            storage[luggage.id] = luggage
        }

        func delete(luggageId: [UUID]) async throws {
            deletedIDBatches.append(luggageId)
            for id in luggageId {
                storage.removeValue(forKey: id)
            }
        }

        func update(_ luggage: TripLuggage) async throws {
            storage[luggage.id] = luggage
        }

        func get(luggageIDs: UUID) async throws -> TripLuggage? {
            storage[luggageIDs]
        }

        func tripExists(id: UUID) async throws -> Bool {
            existingTripIDs.contains(id)
        }
    }

    // MARK: - Fixtures

    private func makeItem(id: UUID = UUID(), name: String = "Camiseta") -> Items {
        Items(id: id, name: name, quantity: 2, size: 1.5, isEssencial: true)
    }

    private func makeSUT(
        existingLuggage: TripLuggage? = nil,
        luggageID: UUID? = nil,
        tripID: UUID? = nil
    ) -> (
        viewModel: TripLuggageViewModel,
        create: SpyCreateTripLuggage,
        update: SpyUpdateTripLuggage,
        delete: SpyDeleteTripLuggage,
        get: SpyGetTripLuggage
    ) {
        let create = SpyCreateTripLuggage()
        let update = SpyUpdateTripLuggage()
        let delete = SpyDeleteTripLuggage()
        let get = SpyGetTripLuggage()

        let viewModel = TripLuggageViewModel(
            create: create,
            update: update,
            delete: delete,
            get: get,
            existingLuggage: existingLuggage,
            luggageID: luggageID,
            tripID: tripID
        )

        return (viewModel, create, update, delete, get)
    }

    // MARK: - Mode & Derived Presentation State

    @Test("It should expose create-mode titles, formatting, and validation state")
    func createModeDerivedProperties() {
        let tripID = UUID()
        let item = makeItem()
        let (viewModel, _, _, _, _) = makeSUT(tripID: tripID)

        #expect(viewModel.isEditing == false)
        #expect(viewModel.isLoading == false)
        #expect(viewModel.state == .ready)
        #expect(viewModel.screenTitle == "Nova Bagagem da Viagem")
        #expect(viewModel.submitButtonTitle == "Adicionar Bagagem")
        #expect(viewModel.litersSummaryText == "G - 70L")
        #expect(viewModel.isEmptyItems)
        #expect(viewModel.itemsCountText == "Nenhum item")
        #expect(viewModel.emptyItemsMessage == "Nenhum item selecionado para esta bagagem.")
        #expect(viewModel.isValid == false)
        #expect(viewModel.canSubmit == false)
        #expect(viewModel.canDelete == false)

        viewModel.name = "  Mala de Bordo  "
        #expect(viewModel.isValid == false) // still missing at least one item for creation

        viewModel.addItem(item)
        #expect(viewModel.isEmptyItems == false)
        #expect(viewModel.itemsCountText == "1 item")
        #expect(viewModel.isValid)
        #expect(viewModel.canSubmit)
        #expect(viewModel.nameErrorMessage == nil)
        #expect(viewModel.hasNameError == false)

        viewModel.addItem(makeItem(name: "Chinelo"))
        #expect(viewModel.itemsCountText == "2 itens")
    }

    @Test("It should accept valid names with Portuguese accents, cedilla, numbers, and spaces")
    func validNameWithAccentsAndNumbersSavesSuccessfully() async throws {
        let tripID = UUID()
        let (viewModel, create, _, _, _) = makeSUT(tripID: tripID)
        viewModel.name = "Mochila Média 2"
        viewModel.addItem(makeItem())

        #expect(viewModel.nameErrorMessage == nil)
        #expect(viewModel.hasNameError == false)
        #expect(viewModel.isValid)
        #expect(viewModel.canSubmit)

        let saved = await viewModel.save()

        #expect(saved)
        #expect(viewModel.showErrorAlert == false)
        let request = try #require(create.receivedRequests.first)
        #expect(request.name == "Mochila Média 2")
    }

    @Test(
        "It should expose inline error, block save, and show invalid-name alert for emojis",
        arguments: ["Mala 🧳", "✈️ Viagem", "Mala 👨‍👩‍👧‍👦", "Mala 1️⃣", "🧳"]
    )
    func invalidEmojiNameBlocksSaveAndExposesFeedback(invalidName: String) async {
        let tripID = UUID()
        let (viewModel, create, update, _, _) = makeSUT(tripID: tripID)
        viewModel.name = invalidName
        viewModel.addItem(makeItem())

        #expect(viewModel.isValid == false)
        #expect(viewModel.canSubmit)
        #expect(viewModel.hasNameError)
        #expect(viewModel.nameErrorMessage == "O nome da mala não pode conter emojis ou caracteres especiais.")

        let saved = await viewModel.save()

        #expect(saved == false)
        #expect(viewModel.showErrorAlert)
        #expect(viewModel.errorAlertTitle == "Nome inválido")
        #expect(viewModel.errorMessage == "O nome da mala não pode conter emojis ou caracteres especiais.")
        #expect(viewModel.showSuccessAlert == false)
        #expect(create.receivedRequests.isEmpty)
        #expect(update.receivedRequests.isEmpty)
    }

    @Test(
        "It should expose inline error, block save, and show invalid-name alert for special characters in edit mode",
        arguments: ["Mala@1", "Mala#2", "Mala!", "Mala?", "Mala$", "Mala%", "Mala-1", "Mala_1", "Mala/1"]
    )
    func invalidSpecialCharactersBlockUpdateAndExposeFeedback(invalidName: String) async {
        let existing = TripLuggage(
            id: UUID(),
            name: "Mala Original",
            litersTotal: .m,
            tripID: UUID(),
            items: [makeItem()]
        )
        let (viewModel, create, update, _, _) = makeSUT(existingLuggage: existing)
        viewModel.name = invalidName

        #expect(viewModel.isValid == false)
        #expect(viewModel.canSubmit)
        #expect(viewModel.hasNameError)
        #expect(viewModel.nameErrorMessage == "O nome da mala não pode conter emojis ou caracteres especiais.")

        let saved = await viewModel.save()

        #expect(saved == false)
        #expect(viewModel.showErrorAlert)
        #expect(viewModel.errorAlertTitle == "Nome inválido")
        #expect(viewModel.errorMessage == "O nome da mala não pode conter emojis ou caracteres especiais.")
        #expect(viewModel.showSuccessAlert == false)
        #expect(create.receivedRequests.isEmpty)
        #expect(update.receivedRequests.isEmpty)
    }

    @Test("It should clear inline error and allow saving once invalid characters are removed")
    func recoveringFromInvalidNameClearsError() async {
        let (viewModel, create, _, _, _) = makeSUT(tripID: UUID())
        viewModel.addItem(makeItem())
        viewModel.name = "   "
        #expect(viewModel.canSubmit == false)

        viewModel.name = "Mala#1"
        #expect(viewModel.hasNameError)
        #expect(viewModel.isValid == false)
        #expect(viewModel.canSubmit)
        #expect(await viewModel.save() == false)
        #expect(viewModel.showErrorAlert)
        #expect(viewModel.errorAlertTitle == "Nome inválido")

        viewModel.name = "Mala de Viagem 1"
        #expect(viewModel.hasNameError == false)
        #expect(viewModel.nameErrorMessage == nil)
        #expect(viewModel.isValid)
        #expect(viewModel.canSubmit)
        #expect(await viewModel.save())
        #expect(viewModel.showErrorAlert == false)
        #expect(viewModel.errorAlertTitle == "Algo deu errado")
        #expect(create.receivedRequests.count == 1)
    }

    @Test("It should expose edit-mode titles and allow deleting when initialized with existing luggage")
    func editModeDerivedProperties() {
        let tripID = UUID()
        let item = makeItem()
        let existing = TripLuggage(
            name: "Mochila",
            litersTotal: .m,
            tripID: tripID,
            items: [item]
        )
        let (viewModel, _, _, _, _) = makeSUT(existingLuggage: existing)

        #expect(viewModel.isEditing)
        #expect(viewModel.isLoading == false)
        #expect(viewModel.screenTitle == "Editar Bagagem da Viagem")
        #expect(viewModel.submitButtonTitle == "Salvar Alterações")
        #expect(viewModel.name == "Mochila")
        #expect(viewModel.litersTotal == .m)
        #expect(viewModel.litersSummaryText == "M - 40L")
        #expect(viewModel.canSubmit)
        #expect(viewModel.canDelete)
    }

    // MARK: - load()

    @Test("It should load an existing trip luggage by id and populate editable fields")
    func loadExistingTripLuggage() async {
        let tripID = UUID()
        let item = makeItem(name: "Notebook")
        let target = TripLuggage(
            id: UUID(),
            name: "Mala Executiva",
            litersTotal: .s,
            tripID: tripID,
            items: [item]
        )
        let (viewModel, _, _, _, get) = makeSUT(luggageID: target.id)
        get.luggageToReturn = target

        #expect(viewModel.isLoading)
        #expect(viewModel.canSubmit == false)
        #expect(viewModel.canDelete == false)

        await viewModel.load()

        #expect(get.requestedIDs == [target.id])
        #expect(viewModel.state == .ready)
        #expect(viewModel.isLoading == false)
        #expect(viewModel.tripLuggage == target)
        #expect(viewModel.name == "Mala Executiva")
        #expect(viewModel.litersTotal == .s)
        #expect(viewModel.items.count == 1)
        #expect(viewModel.showErrorAlert == false)
    }

    @Test("It should transition to notFound when load receives nil")
    func loadNotFoundWhenNil() async {
        let missingID = UUID()
        let (viewModel, _, _, _, get) = makeSUT(luggageID: missingID)

        await viewModel.load()

        #expect(get.requestedIDs == [missingID])
        #expect(viewModel.state == .notFound)
        #expect(viewModel.tripLuggage == nil)
    }

    @Test("It should handle load errors internally and show an error alert")
    func loadFailureShowsAlert() async {
        let (viewModel, _, _, _, get) = makeSUT(luggageID: UUID())
        get.errorToThrow = UnexpectedTestError.failed

        await viewModel.load()

        #expect(viewModel.state == .notFound)
        #expect(viewModel.showErrorAlert)
        #expect(viewModel.errorMessage == "Ocorreu um erro inesperado. Tente novamente.")
        #expect(viewModel.emptyItemsMessage == viewModel.errorMessage)
    }

    @Test("It should skip calling get boundary when load is called in create mode")
    func loadNoOpsInCreateMode() async {
        let (viewModel, _, _, _, get) = makeSUT()

        await viewModel.load()

        #expect(get.requestedIDs.isEmpty)
        #expect(viewModel.state == .ready)
    }

    // MARK: - save() Create & Update

    @Test("It should create a trip luggage with trimmed name and show success alert")
    func saveCreatesTripLuggage() async throws {
        let tripID = UUID()
        let item = makeItem()
        let (viewModel, create, update, _, _) = makeSUT(tripID: tripID)
        viewModel.name = "  Mala Principal  "
        viewModel.litersTotal = .xl
        viewModel.addItem(item)

        let saved = await viewModel.save()

        #expect(saved)
        #expect(viewModel.isSaving == false)
        #expect(viewModel.showSuccessAlert)
        #expect(viewModel.successMessage == "Bagagem adicionada à viagem com sucesso.")
        #expect(viewModel.showErrorAlert == false)
        #expect(update.receivedRequests.isEmpty)

        let request = try #require(create.receivedRequests.first)
        #expect(request.name == "Mala Principal")
        #expect(request.litersTotal == .xl)
        #expect(request.tripID == tripID)
        #expect(request.items.map(\.id) == [item.id])
        #expect(viewModel.tripLuggage?.name == "Mala Principal")
        #expect(viewModel.isEditing)
    }

    @Test("It should update an existing trip luggage when saving in edit mode")
    func saveUpdatesTripLuggage() async throws {
        let tripID = UUID()
        let item = makeItem()
        let existing = TripLuggage(
            id: UUID(),
            name: "Mala Antiga",
            litersTotal: .s,
            tripID: tripID,
            items: [item]
        )
        let (viewModel, create, update, _, _) = makeSUT(existingLuggage: existing)
        viewModel.name = "  Mala Atualizada  "
        viewModel.litersTotal = .l

        let saved = await viewModel.save()

        #expect(saved)
        #expect(create.receivedRequests.isEmpty)
        #expect(viewModel.showSuccessAlert)
        #expect(viewModel.successMessage == "Bagagem da viagem atualizada com sucesso.")
        #expect(viewModel.showErrorAlert == false)

        let request = try #require(update.receivedRequests.first)
        #expect(request.id == existing.id)
        #expect(request.name == "Mala Atualizada")
        #expect(request.litersTotal == .l)
        #expect(viewModel.tripLuggage?.name == "Mala Atualizada")
    }

    @Test("It should fail with emptyTrip alert when saving without an associated trip")
    func saveWithoutTripShowsErrorAlert() async {
        let (viewModel, create, update, _, _) = makeSUT(tripID: nil)
        viewModel.name = "Mala 1"
        viewModel.addItem(makeItem())

        let saved = await viewModel.save()

        #expect(saved == false)
        #expect(create.receivedRequests.isEmpty)
        #expect(update.receivedRequests.isEmpty)
        #expect(viewModel.showErrorAlert)
        #expect(viewModel.showSuccessAlert == false)
        #expect(viewModel.errorMessage == "Selecione uma viagem válida para esta bagagem.")
    }

    @Test("It should translate every TripLuggageUseCaseError and reset previous alerts before saving")
    func saveTranslatesDomainErrorsAndResetsAlerts() async {
        let tripID = UUID()
        let (viewModel, create, _, _, _) = makeSUT(tripID: tripID)
        viewModel.name = "Mala"
        viewModel.addItem(makeItem())
        viewModel.showSuccessAlert = true
        viewModel.successMessage = "Mensagem anterior"

        let cases: [(TripLuggageUseCaseError, String)] = [
            (.emptyName, "Preencha o nome da bagagem."),
            (.invalidLiters, "A capacidade em litros deve ser maior que zero."),
            (.emptyTrip, "Selecione uma viagem válida para esta bagagem."),
            (.emptyItems, "Selecione ao menos um item para adicionar à bagagem."),
            (.notFound, "Bagagem da viagem não encontrada."),
            (.emptyIds, "Nenhuma bagagem foi informada para exclusão.")
        ]

        for (error, expectedMessage) in cases {
            create.errorToThrow = error
            let saved = await viewModel.save()

            #expect(saved == false)
            #expect(viewModel.showSuccessAlert == false)
            #expect(viewModel.successMessage.isEmpty)
            #expect(viewModel.showErrorAlert)
            #expect(viewModel.errorAlertTitle == "Algo deu errado")
            #expect(viewModel.errorMessage == expectedMessage)
        }

        create.errorToThrow = LuggageError.invalidCharacters
        let invalidSaved = await viewModel.save()
        #expect(invalidSaved == false)
        #expect(viewModel.showErrorAlert)
        #expect(viewModel.errorAlertTitle == "Nome inválido")
        #expect(viewModel.errorMessage == "O nome da mala não pode conter emojis ou caracteres especiais.")
    }

    // MARK: - delete()

    @Test("It should delete an existing trip luggage, clear local state, and show success alert")
    func deleteExistingTripLuggage() async throws {
        let tripID = UUID()
        let existing = TripLuggage(
            id: UUID(),
            name: "Mala Extra",
            litersTotal: .m,
            tripID: tripID,
            items: [makeItem()]
        )
        let (viewModel, _, _, delete, _) = makeSUT(existingLuggage: existing)

        let deleted = await viewModel.delete()

        #expect(deleted)
        #expect(viewModel.isDeleting == false)
        #expect(viewModel.tripLuggage == nil)
        #expect(viewModel.items.isEmpty)
        #expect(viewModel.showSuccessAlert)
        #expect(viewModel.successMessage == "Bagagem da viagem excluída com sucesso.")
        #expect(viewModel.showErrorAlert == false)

        let request = try #require(delete.receivedRequests.first)
        #expect(request.ids == [existing.id])
    }

    @Test("It should show an error alert when delete is called without an existing luggage id")
    func deleteWithoutIDShowsError() async {
        let (viewModel, _, _, delete, _) = makeSUT()

        let deleted = await viewModel.delete()

        #expect(deleted == false)
        #expect(delete.receivedRequests.isEmpty)
        #expect(viewModel.showErrorAlert)
        #expect(viewModel.errorMessage == "Nenhuma bagagem foi informada para exclusão.")
    }

    @Test("It should handle delete boundary failures internally without clearing loaded luggage")
    func deleteFailurePreservesState() async {
        let existing = TripLuggage(
            id: UUID(),
            name: "Mala Extra",
            litersTotal: .m,
            tripID: UUID(),
            items: [makeItem()]
        )
        let (viewModel, _, _, delete, _) = makeSUT(existingLuggage: existing)
        delete.errorToThrow = UnexpectedTestError.failed

        let deleted = await viewModel.delete()

        #expect(deleted == false)
        #expect(viewModel.tripLuggage == existing)
        #expect(viewModel.items.count == 1)
        #expect(viewModel.showErrorAlert)
        #expect(viewModel.showSuccessAlert == false)
    }

    // MARK: - Item management

    @Test("It should avoid duplicate items on addItem and remove matching items on removeItem")
    func addAndRemoveItems() {
        let (viewModel, _, _, _, _) = makeSUT()
        let first = makeItem(name: "Escova")
        let second = makeItem(name: "Protetor solar")

        viewModel.addItem(first)
        viewModel.addItem(first)
        viewModel.addItem(second)

        #expect(viewModel.items.map(\.id) == [first.id, second.id])

        viewModel.removeItem(id: first.id)
        #expect(viewModel.items.map(\.id) == [second.id])
    }

    @Test("It should validate and append draft items via commitNewItem")
    func commitNewItemTrimsAndResetsDraft() {
        let (viewModel, _, _, _, _) = makeSUT()

        #expect(viewModel.canAddItem == false)
        viewModel.newItemName = "   "
        #expect(viewModel.canAddItem == false)
        viewModel.commitNewItem()
        #expect(viewModel.items.isEmpty)

        viewModel.newItemName = "  Carregador  "
        #expect(viewModel.canAddItem)
        viewModel.commitNewItem()

        #expect(viewModel.newItemName.isEmpty)
        #expect(viewModel.items.map(\.name) == ["Carregador"])
    }

    @Test("It should resolve the owning trip when loaded in create mode with tripID")
    func loadResolvesTripByTripID() async {
        let trip = Fixture.trip(destination: "Curitiba")
        let getTrips = SpyGetTripUseCase(trips: [trip])
        let viewModel = TripLuggageViewModel(
            create: SpyCreateTripLuggage(),
            update: SpyUpdateTripLuggage(),
            delete: SpyDeleteTripLuggage(),
            get: SpyGetTripLuggage(),
            getTrips: getTrips,
            tripID: trip.id
        )

        #expect(viewModel.isLoading)
        await viewModel.load()

        #expect(viewModel.state == .ready)
        #expect(viewModel.tripID == trip.id)
    }

    // MARK: - TripLuggage Use Cases (Create, Delete, Get, Update)

    @Test("CreateTripLuggageUseCase validates name rules, items, and trip existence before creating")
    func createTripLuggageUseCaseBehavior() async throws {
        let repository = InMemoryTripLuggageRepository()
        let useCase = CreateTripLuggageUseCase(repository: repository)
        let tripID = UUID()
        let item = makeItem()
        repository.existingTripIDs.insert(tripID)

        await #expect(throws: TripLuggageUseCaseError.emptyName) {
            try await useCase.create(
                CreateTripLuggageRequest(id: UUID(), name: "   ", litersTotal: .m, tripID: tripID, items: [item])
            )
        }

        for invalidName in ["Mala 🧳", "✈️ Viagem", "Mala 👨‍👩‍👧‍👦", "Mala@1", "Mala#2", "Mala!"] {
            await #expect(throws: LuggageError.invalidCharacters) {
                try await useCase.create(
                    CreateTripLuggageRequest(id: UUID(), name: invalidName, litersTotal: .m, tripID: tripID, items: [item])
                )
            }
        }
        #expect(repository.storage.isEmpty)

        let response = try await useCase.create(
            CreateTripLuggageRequest(id: UUID(), name: "  Mala de Viagem 1  ", litersTotal: .l, tripID: tripID, items: [item])
        )
        #expect(response.name == "Mala de Viagem 1")
        #expect(try await repository.get(luggageIDs: response.id)?.name == "Mala de Viagem 1")
    }

    @Test("DeleteTripLuggageUseCase rejects empty ids and deletes valid ids through repository")
    func deleteTripLuggageUseCaseBehavior() async throws {
        let repository = InMemoryTripLuggageRepository()
        let useCase = DeleteTripLuggageUseCase(repository: repository)
        let luggage = TripLuggage(name: "Mala", litersTotal: .s, tripID: UUID(), items: [])
        try await repository.add(luggage)

        await #expect(throws: TripLuggageUseCaseError.emptyIds) {
            try await useCase.delete(DeleteTripLuggageRequest(ids: []))
        }

        try await useCase.delete(DeleteTripLuggageRequest(ids: [luggage.id]))
        #expect(repository.deletedIDBatches == [[luggage.id]])
        #expect(try await repository.get(luggageIDs: luggage.id) == nil)
    }

    @Test("GetTripLuggageUseCase returns matching luggage or nil from repository")
    func getTripLuggageUseCaseBehavior() async throws {
        let repository = InMemoryTripLuggageRepository()
        let useCase = GetTripLuggageUseCase(repository: repository)
        let luggage = TripLuggage(name: "Mala M", litersTotal: .m, tripID: UUID(), items: [])
        try await repository.add(luggage)

        let found = try await useCase.get(id: luggage.id)
        let missing = try await useCase.get(id: UUID())

        #expect(found == luggage)
        #expect(missing == nil)
    }

    @Test("UpdateTripLuggageUseCase validates name, trip existence, and record existence before updating")
    func updateTripLuggageUseCaseBehavior() async throws {
        let repository = InMemoryTripLuggageRepository()
        let useCase = UpdateTripLuggageUseCase(repository: repository)
        let tripID = UUID()
        let item = makeItem()
        let luggage = TripLuggage(name: "Antiga", litersTotal: .s, tripID: tripID, items: [item])
        try await repository.add(luggage)
        repository.existingTripIDs.insert(tripID)

        await #expect(throws: TripLuggageUseCaseError.emptyName) {
            try await useCase.update(
                UpdateTripLuggageRequest(id: luggage.id, name: "   ", litersTotal: .m, tripID: tripID, items: [item])
            )
        }

        for invalidName in ["Mala 🧳", "✈️ Viagem", "Mala 👨‍👩‍👧‍👦", "Mala@1", "Mala#2", "Mala!"] {
            await #expect(throws: LuggageError.invalidCharacters) {
                try await useCase.update(
                    UpdateTripLuggageRequest(id: luggage.id, name: invalidName, litersTotal: .m, tripID: tripID, items: [item])
                )
            }
        }
        #expect(try await repository.get(luggageIDs: luggage.id)?.name == "Antiga")

        let unknownTripID = UUID()
        await #expect(throws: TripLuggageUseCaseError.emptyTrip) {
            try await useCase.update(
                UpdateTripLuggageRequest(id: luggage.id, name: "Nova", litersTotal: .m, tripID: unknownTripID, items: [item])
            )
        }

        await #expect(throws: TripLuggageUseCaseError.notFound) {
            try await useCase.update(
                UpdateTripLuggageRequest(id: UUID(), name: "Nova", litersTotal: .m, tripID: tripID, items: [item])
            )
        }

        let response = try await useCase.update(
            UpdateTripLuggageRequest(id: luggage.id, name: "  Atualizada  ", litersTotal: .xl, tripID: tripID, items: [item])
        )

        #expect(response.id == luggage.id)
        #expect(response.name == "Atualizada")
        #expect(response.litersTotal == .xl)
        #expect(try await repository.get(luggageIDs: luggage.id)?.name == "Atualizada")
    }
}
