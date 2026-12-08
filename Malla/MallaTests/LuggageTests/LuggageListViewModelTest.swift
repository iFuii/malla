//
//  LuggageListViewModelTests.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 06/12/26.
//
import Testing
@testable import Malla
import Foundation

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
    }

    @Test("It should show the error alert when deleting a luggage that does not exist")
    func deleteNotFoundShowsErrorAlert() async {
        await viewModel.delete(UUID())

        #expect(viewModel.showErrorAlert)
        #expect(viewModel.showSucessAlert == false)
    }

    // MARK: getAllLuggages

    @Test("It should be possible to get all luggages")
    func getAllSucess() async throws {
        let luggage = Luggage(id: UUID(), name: "Small Luggage", liters: .s, occupation: 2.0)
        let luggage2 = Luggage(id: UUID(), name: "Big Luggage", liters: .xl, occupation: 4.0)
        try await repository.add(luggage)
        try await repository.add(luggage2)

        let result = await viewModel.getAllLuggages()

        #expect(result?.count == 2)
        #expect(result?.first?.name == luggage.name)
        #expect(result?.first?.liters == luggage.liters)
        #expect(result?.first?.occupation == luggage.occupation)

        #expect(result?[1].name == luggage2.name)
        #expect(result?[1].liters == luggage2.liters)
        #expect(result?[1].occupation == luggage2.occupation)
    }

    // MARK: load

    @Test("It should fill the luggage list when loading")
    func loadFillsLuggage() async throws {
        let luggage = Luggage(id: UUID(), name: "Small Luggage", liters: .s, occupation: 2.0)
        let luggage2 = Luggage(id: UUID(), name: "Big Luggage", liters: .xl, occupation: 4.0)
        try await repository.add(luggage)
        try await repository.add(luggage2)

        await viewModel.load()

        #expect(viewModel.luggages?.count == 2)
        #expect(viewModel.luggages?.map(\.id) == [luggage.id, luggage2.id])
        #expect(viewModel.errorMessage.isEmpty)
    }

    @Test("It should leave the list empty when there are no luggages")
    func loadEmpty() async {
        await viewModel.load()

        #expect(viewModel.luggages?.isEmpty == true)
        #expect(viewModel.errorMessage.isEmpty)
    }

    // MARK: delete + load

    @Test("It should delete a luggage and reload the list")
    func deleteThenLoadUpdatesList() async throws {
        let luggage = Luggage(id: UUID(), name: "Small Luggage", liters: .s, occupation: 2.0)
        let luggage2 = Luggage(id: UUID(), name: "Big Luggage", liters: .xl, occupation: 4.0)
        try await repository.add(luggage)
        try await repository.add(luggage2)
        await viewModel.load()

        await viewModel.delete(luggage.id)
        await viewModel.load()

        #expect(viewModel.luggages?.count == 1)
        #expect(viewModel.luggages?.first?.id == luggage2.id)
    }
}
