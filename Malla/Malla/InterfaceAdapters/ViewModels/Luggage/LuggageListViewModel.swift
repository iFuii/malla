//
//  LuggageListViewModel.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 03/12/26.
//
import Foundation
import Observation

/// View model for the "My Luggage" screen: listing, deletion and alert state.
///
/// It depends only on the luggage input boundaries (``GetLuggageInputBoundary`` and
/// ``DeleteLuggageInputBoundary``), so it knows nothing about SwiftData or repositories.
/// Domain failures are reported through ``LuggageError`` and translated into user-facing
/// messages here.
///
/// ## Loading state
///
/// ``luggages`` is `nil` until the first call to ``load()`` finishes. The view uses this to
/// show a progress indicator instead of an empty state while data is still being fetched.
@Observable
class LuggageListViewModel {
    private let deleteUseCase: any DeleteLuggageInputBoundary
    private let getUseCase: any GetLuggageInputBoundary

    /// Message shown by the success alert after a luggage is deleted.
    let sucessAlertMessage: String = "Bagagem deletada com sucesso"
    /// Message shown by the error alert. Empty when there is no error.
    var errorMessage = ""
    /// Whether the success alert is visible.
    var showSucessAlert: Bool = false
    /// Whether the error alert is visible.
    var showErrorAlert: Bool = false

    /// The luggage shown on screen.
    ///
    /// `nil` means the first load has not finished yet; an empty array means it finished and
    /// there is nothing to show (including when loading failed).
    var luggages: [Luggage]?

    /// Creates the view model.
    ///
    /// - Parameters:
    ///   - delete: The use case that deletes a luggage.
    ///   - get: The use case that reads the stored luggage.
    init(delete: any DeleteLuggageInputBoundary, get: any GetLuggageInputBoundary) {
        self.deleteUseCase = delete
        self.getUseCase = get
    }

    /// Deletes the luggage with the given identifier and updates the alert state.
    ///
    /// All errors are handled internally: ``LuggageError/notFound`` and any other failure set
    /// ``errorMessage`` and ``showErrorAlert``; success sets ``showSucessAlert``.
    ///
    /// - Parameter id: The identifier of the luggage to delete.
    func delete(_ id: UUID) async {
        errorMessage = ""
        showSucessAlert = false
        showErrorAlert = false
        do {
            try await deleteUseCase.deleteLuggage(id)
            showSucessAlert = true
        } catch LuggageError.notFound {
            errorMessage = "Não foi possível deletar a sua bagagem."
            showErrorAlert = true
        } catch {
            errorMessage = "Ocorreu um erro inesperado ao deletar a bagagem."
            showErrorAlert = true
        }
    }

    /// Reads all stored luggage without changing ``luggages``.
    ///
    /// - Returns: The stored luggage, or `nil` if reading failed (the error alert is shown).
    func getAllLuggages() async -> [Luggage]? {
        do {
            return try await getUseCase.getAllLuggages()
        } catch {
            errorMessage = "Ocorreu um erro inesperado ao obter as suas bagagens."
            showErrorAlert = true
            return nil
        }
    }

    /// Loads the luggage list shown by the view and publishes it in ``luggages``.
    ///
    /// On failure the list becomes empty and the error alert is shown. An error message that
    /// is still on screen (for example a failed deletion) is not cleared by a successful load.
    func load() async {
        do {
            luggages = try await getUseCase.getAllLuggages() ?? []
            // Does not erase the message of an alert that is still visible.
            if !showErrorAlert { errorMessage = "" }
        } catch {
            luggages = []
            errorMessage = "Não foi possível carregar as bagagens."
            showSucessAlert = false
            showErrorAlert = true
        }
    }
}
