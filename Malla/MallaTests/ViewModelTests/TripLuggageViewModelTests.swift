//
//  TripLuggageViewModelTests.swift
//  MallaTests
//

import Foundation
import Testing
@testable import Malla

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
                name: request.name,
                litersTotal: request.litersTotal,
                trip: request.trip,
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
                trip: request.trip,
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

    private func makeTripModel(id: UUID = UUID()) -> TripModel {
        TripModel(
            id: id,
            name: "Florianópolis",
            date: Date.now,
            UFPicture: .sc,
            type: .freeTime,
            duration: 5,
            ufOrigin: .sp,
            ufDestination: .sc,
            origin: "São Paulo",
            destination: "Florianópolis"
        )
    }

    private func makeItemModel(id: UUID = UUID(), name: String = "Camiseta") -> TripItemModel {
        TripItemModel(id: id, name: name, quantity: 2, size: 1.5, isEssencial: true)
    }

    private func makeSUT(
        existingLuggage: TripLuggage? = nil,
        luggageID: UUID? = nil,
        trip: TripModel? = nil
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
            trip: trip
        )

        return (viewModel, create, update, delete, get)
    }

    // MARK: - Mode & Derived Presentation State

    @Test("It should expose create-mode titles, formatting, and validation state")
    func createModeDerivedProperties() {
        let trip = makeTripModel()
        let item = makeItemModel()
        let (viewModel, _, _, _, _) = makeSUT(trip: trip)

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

        viewModel.addItem(makeItemModel(name: "Chinelo"))
        #expect(viewModel.itemsCountText == "2 itens")
    }

    @Test("It should expose edit-mode titles and allow deleting when initialized with existing luggage")
    func editModeDerivedProperties() {
        let trip = makeTripModel()
        let item = makeItemModel()
        let existing = TripLuggage(
            name: "Mochila",
            litersTotal: .m,
            trip: trip,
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
        let trip = makeTripModel()
        let item = makeItemModel(name: "Notebook")
        let target = TripLuggage(
            id: UUID(),
            name: "Mala Executiva",
            litersTotal: .s,
            trip: trip,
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
        let trip = makeTripModel()
        let item = makeItemModel()
        let (viewModel, create, update, _, _) = makeSUT(trip: trip)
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
        #expect(request.trip.id == trip.id)
        #expect(request.items.map(\.id) == [item.id])
        #expect(viewModel.tripLuggage?.name == "Mala Principal")
        #expect(viewModel.isEditing)
    }

    @Test("It should update an existing trip luggage when saving in edit mode")
    func saveUpdatesTripLuggage() async throws {
        let trip = makeTripModel()
        let item = makeItemModel()
        let existing = TripLuggage(
            id: UUID(),
            name: "Mala Antiga",
            litersTotal: .s,
            trip: trip,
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
        let (viewModel, create, update, _, _) = makeSUT(trip: nil)
        viewModel.name = "Mala 1"
        viewModel.addItem(makeItemModel())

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
        let trip = makeTripModel()
        let (viewModel, create, _, _, _) = makeSUT(trip: trip)
        viewModel.name = "Mala"
        viewModel.addItem(makeItemModel())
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
            #expect(viewModel.errorMessage == expectedMessage)
        }
    }

    // MARK: - delete()

    @Test("It should delete an existing trip luggage, clear local state, and show success alert")
    func deleteExistingTripLuggage() async throws {
        let trip = makeTripModel()
        let existing = TripLuggage(
            id: UUID(),
            name: "Mala Extra",
            litersTotal: .m,
            trip: trip,
            items: [makeItemModel()]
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
            trip: makeTripModel(),
            items: [makeItemModel()]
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
        let first = makeItemModel(name: "Escova")
        let second = makeItemModel(name: "Protetor solar")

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
        #expect(viewModel.trip?.id == trip.id)
        #expect(viewModel.trip?.destination == "Curitiba")
    }

    // MARK: - TripLuggage Use Cases (Delete, Get, Update)

    @Test("DeleteTripLuggageUseCase rejects empty ids and deletes valid ids through repository")
    func deleteTripLuggageUseCaseBehavior() async throws {
        let repository = InMemoryTripLuggageRepository()
        let useCase = DeleteTripLuggageUseCase(repository: repository)
        let luggage = TripLuggage(name: "Mala", litersTotal: .s, trip: makeTripModel(), items: [])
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
        let luggage = TripLuggage(name: "Mala M", litersTotal: .m, trip: makeTripModel(), items: [])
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
        let trip = makeTripModel()
        let item = makeItemModel()
        let luggage = TripLuggage(name: "Antiga", litersTotal: .s, trip: trip, items: [item])
        try await repository.add(luggage)
        repository.existingTripIDs.insert(trip.id)

        await #expect(throws: TripLuggageUseCaseError.emptyName) {
            try await useCase.update(
                UpdateTripLuggageRequest(id: luggage.id, name: "   ", litersTotal: .m, trip: trip, items: [item])
            )
        }

        let unknownTrip = makeTripModel()
        await #expect(throws: TripLuggageUseCaseError.emptyTrip) {
            try await useCase.update(
                UpdateTripLuggageRequest(id: luggage.id, name: "Nova", litersTotal: .m, trip: unknownTrip, items: [item])
            )
        }

        await #expect(throws: TripLuggageUseCaseError.notFound) {
            try await useCase.update(
                UpdateTripLuggageRequest(id: UUID(), name: "Nova", litersTotal: .m, trip: trip, items: [item])
            )
        }

        let response = try await useCase.update(
            UpdateTripLuggageRequest(id: luggage.id, name: "  Atualizada  ", litersTotal: .xl, trip: trip, items: [item])
        )

        #expect(response.id == luggage.id)
        #expect(response.name == "Atualizada")
        #expect(response.litersTotal == .xl)
        #expect(try await repository.get(luggageIDs: luggage.id)?.name == "Atualizada")
    }
}
