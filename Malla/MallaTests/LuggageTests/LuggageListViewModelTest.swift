//
//  LuggageListViewModelTests.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 06/12/26.
//
import Testing
@testable import Malla
import Foundation

@MainActor
struct LuggageListViewModelTests {
    private let repository = MockLuggageRepository()
    private let deleteUseCase: DeleteLuggageUseCase
    private let getUseCase: GetLuggageUseCase
    private let viewModel: LuggageListViewModel

    init() {
        self.deleteUseCase = DeleteLuggageUseCase(luggageRepository: repository)
        self.getUseCase = GetLuggageUseCase(luggageRepository: repository)
        self.viewModel = LuggageListViewModel(delete: deleteUseCase, get: getUseCase)
    }

    // MARK: delete

    @Test("It should be possible to delete a luggage")
    func testDelete() async throws {
        let luggage = Luggage(id: UUID(), name: "Small Luggage", liters: .s, occupation: 2.0)
        try await repository.add(luggage)

        await viewModel.delete(luggage.id)

        await #expect(throws: LuggageError.notFound) {
            try await repository.getLuggage(id: luggage.id)
        }
        #expect(viewModel.showSuccessAlert)
        #expect(viewModel.luggages?.isEmpty == true)
    }

    @Test("It should show the error alert when deleting a luggage that does not exist")
    func deleteNotFoundShowsErrorAlert() async {
        await viewModel.delete(UUID())

        #expect(viewModel.showErrorAlert)
        #expect(viewModel.showSuccessAlert == false)
    }

    @Test("It should delete a luggage and reload the list automatically")
    func deleteReloadsListAutomatically() async throws {
        let luggage = Luggage(id: UUID(), name: "Small Luggage", liters: .s, occupation: 2.0)
        let luggage2 = Luggage(id: UUID(), name: "Big Luggage", liters: .xl, occupation: 4.0)
        try await repository.add(luggage)
        try await repository.add(luggage2)
        await viewModel.load()

        await viewModel.delete(luggage.id)

        #expect(viewModel.showSuccessAlert)
        #expect(viewModel.luggages?.count == 1)
        #expect(viewModel.luggages?.first?.id == luggage2.id)
    }

    // MARK: load

    @Test("It should fill the luggage list when loading")
    func loadFillsLuggage() async throws {
        #expect(viewModel.isLoading)

        let luggage = Luggage(id: UUID(), name: "Small Luggage", liters: .s, occupation: 2.0)
        let luggage2 = Luggage(id: UUID(), name: "Big Luggage", liters: .xl, occupation: 4.0)
        try await repository.add(luggage)
        try await repository.add(luggage2)

        await viewModel.load()

        #expect(viewModel.isLoading == false)
        #expect(viewModel.isEmpty == false)
        #expect(viewModel.luggages?.count == 2)
        #expect(viewModel.luggages?.map(\.id) == [luggage.id, luggage2.id])
        #expect(viewModel.luggages?.first?.name == luggage.name)
        #expect(viewModel.luggages?.first?.liters == luggage.liters)
        #expect(viewModel.luggages?.first?.occupation == luggage.occupation)
        #expect(viewModel.luggages?[1].name == luggage2.name)
        #expect(viewModel.luggages?[1].liters == luggage2.liters)
        #expect(viewModel.luggages?[1].occupation == luggage2.occupation)
        #expect(viewModel.errorMessage.isEmpty)
    }

    @Test("It should leave the list empty and expose default empty state message when there are no luggages")
    func loadEmpty() async {
        await viewModel.load()

        #expect(viewModel.isLoading == false)
        #expect(viewModel.isEmpty)
        #expect(viewModel.luggages?.isEmpty == true)
        #expect(viewModel.errorMessage.isEmpty)
        #expect(viewModel.emptyStateMessage == "Cadastre suas malas para selecioná-las em suas viagens e organizar tudo o que vai levar em cada uma.")
    }

    @Test("It should set an empty list on initial load error and expose the error in emptyStateMessage")
    func loadInitialFailureSetsEmptyList() async {
        let failingGet = StubGetLuggageUseCase(result: .failure(StubError.failed))
        let sut = LuggageListViewModel(delete: deleteUseCase, get: failingGet)

        await sut.load()

        #expect(sut.isLoading == false)
        #expect(sut.isEmpty)
        #expect(sut.luggages?.isEmpty == true)
        #expect(sut.showErrorAlert)
        #expect(sut.showSuccessAlert == false)
        #expect(sut.emptyStateMessage == sut.errorMessage)
        #expect(!sut.errorMessage.isEmpty)
    }

    @Test("It should keep previously loaded items when a refresh load fails")
    func loadRefreshFailurePreservesExistingItems() async {
        let luggage = Luggage(id: UUID(), name: "Small Luggage", liters: .s, occupation: 2.0)
        let stubGet = StubGetLuggageUseCase(result: .success([luggage]))
        let sut = LuggageListViewModel(delete: deleteUseCase, get: stubGet)

        await sut.load()
        #expect(sut.luggages?.count == 1)

        stubGet.result = .failure(StubError.failed)
        await sut.load()

        #expect(sut.showErrorAlert)
        #expect(sut.showSuccessAlert == false)
        #expect(sut.luggages?.count == 1)
        #expect(sut.luggages?.first?.id == luggage.id)
    }
}

private enum StubError: Error {
    case failed
}

@MainActor
private final class StubGetLuggageUseCase: GetLuggageInputBoundary {
    var result: Result<[Luggage]?, any Error>

    init(result: Result<[Luggage]?, any Error>) {
        self.result = result
    }

    func getAllLuggages() async throws -> [Luggage]? {
        try result.get()
    }

    func getLuggage(id: UUID) async throws -> Luggage? {
        guard let list = try result.get(), let found = list.first(where: { $0.id == id }) else {
            throw LuggageError.notFound
        }
        return found
    }
}
