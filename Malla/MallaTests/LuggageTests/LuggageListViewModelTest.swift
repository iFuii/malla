//
//  LuggageListViewModelTests.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 06/12/26.
//
import Testing
@testable import Malla
import Foundation

/// Unit tests for ``LuggageListViewModel`` covering loading, deletion, confirmation state, and alerts.
@MainActor
struct LuggageListViewModelTests {
    private let repository = MockLuggageRepository()
    private let deleteUseCase: DeleteLuggageUseCase
    private let getUseCase: GetLuggageUseCase
    private let viewModel: LuggageListViewModel
    private let getTrips = SpyGetTripUseCase()

    init() {
        self.deleteUseCase = DeleteLuggageUseCase(luggageRepository: repository)
        self.getUseCase = GetLuggageUseCase(luggageRepository: repository)
        self.viewModel = LuggageListViewModel(delete: deleteUseCase, get: getUseCase, getTrips: getTrips)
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
        let sut = LuggageListViewModel(delete: deleteUseCase, get: failingGet, getTrips: getTrips)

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
        let sut = LuggageListViewModel(delete: deleteUseCase, get: stubGet, getTrips: getTrips)

        await sut.load()
        #expect(sut.luggages?.count == 1)

        stubGet.result = .failure(StubError.failed)
        await sut.load()

        #expect(sut.showErrorAlert)
        #expect(sut.showSuccessAlert == false)
        #expect(sut.luggages?.count == 1)
        #expect(sut.luggages?.first?.id == luggage.id)
    }

    // MARK: delete confirmation
    
    @Test("It should count trips using the selected luggage")
    func countAffectedTrips() async {
        let luggage = Fixture.luggage()
        getTrips.trips = [
            Fixture.trip(luggageIDs: [luggage.id]),
            Fixture.trip(luggageIDs: [luggage.id]),
            Fixture.trip(luggageIDs: [UUID()])
        ]
        
        await viewModel.requestDelete(luggage)
        
        #expect(viewModel.affectedTripsCount == 2)
    }
    
    @Test("It should return zero when no trips use the selected luggage")
    func countNoAffectedTrips() async {
        let luggage = Fixture.luggage()
        
        getTrips.trips = [
            Fixture.trip(luggageIDs: [UUID()]),
            Fixture.trip(luggageIDs: [UUID()]),
            Fixture.trip(luggageIDs: [UUID()])
        ]
        
        await viewModel.requestDelete(luggage)
        
        #expect(viewModel.affectedTripsCount == 0)
    }

    /// Verifies that ``LuggageListViewModel/requestDelete(_:)`` stages the selected luggage
    /// without removing it from the repository until confirmation.
    ///
    /// - Precondition: A luggage item is stored in `MockLuggageRepository` and loaded.
    /// - Expected result: `luggageToDelete` holds the item, `isShowingDeleteConfirmation` is `true`,
    ///   and the repository still contains the item.
    @Test("It should stage luggage for deletion without removing it immediately")
    func requestDeleteStagesLuggageWithoutDeleting() async throws {
        let luggage = Luggage(id: UUID(), name: "Mala de Bordo", liters: .m, occupation: 0)
        try await repository.add(luggage)
        await viewModel.load()

        await viewModel.requestDelete(luggage)

        #expect(viewModel.luggageToDelete?.id == luggage.id)
        #expect(viewModel.isShowingDeleteConfirmation == true)
        #expect(viewModel.luggages?.count == 1)
        #expect(try #require(try await repository.getLuggage(id: luggage.id)).id == luggage.id)
    }

    /// Verifies that ``LuggageListViewModel/cancelDelete()`` and dismissing the alert binding
    /// clear the pending luggage without deleting anything.
    ///
    /// - Precondition: `luggageToDelete` is populated after ``LuggageListViewModel/requestDelete(_:)``.
    /// - Expected result: `luggageToDelete` becomes `nil`, `isShowingDeleteConfirmation` is `false`,
    ///   and the luggage remains persisted.
    @Test("It should clear staged luggage without deleting when cancelled")
    func cancelDeleteClearsPendingLuggageWithoutDeleting() async throws {
        let luggage = Luggage(id: UUID(), name: "Mochila", liters: .s, occupation: 0)
        try await repository.add(luggage)
        await viewModel.load()

        await viewModel.requestDelete(luggage)
        viewModel.cancelDelete()

        #expect(viewModel.luggageToDelete == nil)
        #expect(viewModel.isShowingDeleteConfirmation == false)
        #expect(try #require(try await repository.getLuggage(id: luggage.id)).id == luggage.id)
        
        await viewModel.requestDelete(luggage)
        viewModel.isShowingDeleteConfirmation = false

        #expect(viewModel.luggageToDelete == nil)
        #expect(try #require(try await repository.getLuggage(id: luggage.id)).id == luggage.id)
    }

    /// Verifies that ``LuggageListViewModel/confirmDelete()`` clears the pending state, deletes
    /// the staged luggage, shows the success alert, and reloads the list.
    ///
    /// - Precondition: Two luggage items exist and one is staged via `requestDelete(_:)`.
    /// - Expected result: Staged item is deleted, `luggageToDelete` is `nil`, `showSuccessAlert`
    ///   is `true`, and `luggages` contains only the remaining item.
    @Test("It should delete staged luggage and reload list on confirmDelete")
    func confirmDeleteRemovesStagedLuggageAndReloads() async throws {
        let first = Luggage(id: UUID(), name: "Mala 1", liters: .s, occupation: 0)
        let second = Luggage(id: UUID(), name: "Mala 2", liters: .l, occupation: 0)
        try await repository.add(first)
        try await repository.add(second)
        await viewModel.load()

        await viewModel.requestDelete(first)
        await viewModel.confirmDelete()

        #expect(viewModel.luggageToDelete == nil)
        #expect(viewModel.isShowingDeleteConfirmation == false)
        #expect(viewModel.showSuccessAlert == true)
        #expect(viewModel.luggages?.map(\.id) == [second.id])
        await #expect(throws: LuggageError.notFound) {
            try await repository.getLuggage(id: first.id)
        }
    }

    /// Verifies that ``LuggageListViewModel/confirmDelete()`` is a safe no-op when no luggage
    /// is staged for deletion.
    ///
    /// - Precondition: `luggageToDelete` is `nil`.
    /// - Expected result: No deletion occurs and neither success nor error alert is shown.
    @Test("It should do nothing on confirmDelete when no luggage is staged")
    func confirmDeleteWithoutStagedLuggageDoesNothing() async throws {
        let luggage = Luggage(id: UUID(), name: "Mala Única", liters: .m, occupation: 0)
        try await repository.add(luggage)
        await viewModel.load()

        await viewModel.confirmDelete()

        #expect(viewModel.showSuccessAlert == false)
        #expect(viewModel.showErrorAlert == false)
        #expect(viewModel.luggages?.count == 1)
    }

    /// Verifies that ``LuggageListViewModel/confirmDelete()`` clears the staged luggage and
    /// surfaces an error alert when the underlying deletion fails.
    ///
    /// - Precondition: A luggage item not present in the repository is staged for deletion.
    /// - Expected result: `luggageToDelete` is reset to `nil` and `showErrorAlert` becomes `true`.
    @Test("It should clear staged luggage and show error alert when confirmDelete fails")
    func confirmDeleteFailureClearsPendingAndShowsErrorAlert() async {
        let missing = Luggage(id: UUID(), name: "Inexistente", liters: .s, occupation: 0)

        await viewModel.requestDelete(missing)
        await viewModel.confirmDelete()

        #expect(viewModel.luggageToDelete == nil)
        #expect(viewModel.showSuccessAlert == false)
        #expect(viewModel.showErrorAlert == true)
    }

    /// Verifies that ``LuggageListViewModel/confirmDelete(_:)`` still deletes the presented
    /// luggage after SwiftUI dismisses the alert binding (`isShowingDeleteConfirmation = false`)
    /// before the asynchronous confirmation task begins executing.
    ///
    /// - Precondition: Two luggage items are loaded and one is staged via `requestDelete(_:)`.
    /// - Expected result: Even after `isShowingDeleteConfirmation` is set to `false` (clearing
    ///   `luggageToDelete`), `confirmDelete(_:)` deletes the captured item from the repository
    ///   and updates `luggages`.
    @Test("It should delete presented luggage even after alert binding clears luggageToDelete")
    func confirmDeleteWithPresentedLuggageDeletesAfterAlertDismissal() async throws {
        let first = Luggage(id: UUID(), name: "Mala 1", liters: .s, occupation: 0)
        let second = Luggage(id: UUID(), name: "Mala 2", liters: .l, occupation: 0)
        try await repository.add(first)
        try await repository.add(second)
        await viewModel.load()

        await viewModel.requestDelete(first)
        let presented = try #require(viewModel.luggageToDelete)
        viewModel.isShowingDeleteConfirmation = false

        await viewModel.confirmDelete(presented)

        #expect(viewModel.luggageToDelete == nil)
        #expect(viewModel.showSuccessAlert == true)
        #expect(viewModel.luggages?.map(\.id) == [second.id])
        await #expect(throws: LuggageError.notFound) {
            try await repository.getLuggage(id: first.id)
        }
    }

    /// Verifies that ``LuggageListViewModel/delete(_:)`` immediately removes the deleted item
    /// from `luggages` before reloading, so a failed refresh does not leave the deleted item visible.
    ///
    /// - Precondition: Two luggage items are loaded and the reload use case is configured to fail.
    /// - Expected result: The deleted item is removed from both the repository and `luggages`.
    @Test("It should remove deleted luggage from list immediately even if refresh fails")
    func deleteRemovesItemImmediatelyEvenIfReloadFails() async throws {
        let first = Luggage(id: UUID(), name: "Mala 1", liters: .s, occupation: 0)
        let second = Luggage(id: UUID(), name: "Mala 2", liters: .l, occupation: 0)
        try await repository.add(first)
        try await repository.add(second)
        let stubGet = StubGetLuggageUseCase(result: .success([first, second]))
        let sut = LuggageListViewModel(delete: deleteUseCase, get: stubGet, getTrips: getTrips)
        await sut.load()

        stubGet.result = .failure(StubError.failed)
        await sut.delete(first.id)

        #expect(sut.luggages?.map(\.id) == [second.id])
        await #expect(throws: LuggageError.notFound) {
            try await repository.getLuggage(id: first.id)
        }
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
