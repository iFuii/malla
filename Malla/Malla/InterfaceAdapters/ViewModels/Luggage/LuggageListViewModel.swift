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
/// ``luggages`` is `nil` until the first call to ``load()`` finishes. The view reads
/// ``isLoading``, ``isEmpty``, and ``emptyStateMessage`` to render the loading indicator,
/// empty state, or luggage grid without duplicating presentation logic.
@MainActor
@Observable
final class LuggageListViewModel {
    private let deleteUseCase: any DeleteLuggageInputBoundary
    private let getUseCase: any GetLuggageInputBoundary
    private let getTrips: any GetTripInputBoundary
    
    /// Message shown by the success alert after a luggage is deleted.
    let successAlertMessage: String = "Bagagem deletada com sucesso"
    /// Message shown by the error alert. Empty when there is no error.
    var errorMessage = ""
    /// Whether the success alert is visible.
    var showSuccessAlert: Bool = false
    /// Whether the error alert is visible.
    var showErrorAlert: Bool = false
    /// Luggage item staged for deletion while the confirmation alert is displayed.
    var luggageToDelete: Luggage?
    /// Number of trips currently using the luggage pending deletion.
    private(set) var affectedTripsCount: Int = 0
    
    /// Whether the delete confirmation alert is currently presented.
    var isShowingDeleteConfirmation: Bool {
        get { luggageToDelete != nil }
        set {
            if !newValue {
                luggageToDelete = nil
            }
        }
    }
    
    /// The luggage shown on screen.
    ///
    /// `nil` means the first load has not finished yet; an empty array means it finished and
    /// there is nothing to show (including when the initial load failed).
    var luggages: [Luggage]?
    
    /// Whether the initial load is still in progress.
    var isLoading: Bool { luggages == nil }
    
    /// Whether there are no luggages to display.
    var isEmpty: Bool { (luggages ?? []).isEmpty }
    
    /// Message displayed in the empty state: ``errorMessage`` when non-empty, or the default hint.
    var emptyStateMessage: String {
        errorMessage.isEmpty
        ? "Cadastre suas malas para selecioná-las em suas viagens e organizar tudo o que vai levar em cada uma."
        : errorMessage
    }
    
    /// Builds the deletion confirmation message based on how
    /// many trips currently use the selected luggage.
    func deleteConfirmationMessage(for luggage: Luggage) -> String {
        switch affectedTripsCount {
        case 0:
            return "A bagagem \"\(luggage.name)\" será removida permanentemente. Esta ação não pode ser desfeita."

        case 1:
            return "A bagagem \"\(luggage.name)\" está sendo utilizada em 1 viagem. Ao excluí-la, seus itens deixarão de aparecer no checklist."

        default:
            return "A bagagem \"\(luggage.name)\" está sendo utilizada em \(affectedTripsCount) viagens. Ao excluí-la, seus itens deixarão de aparecer nos checklists."
        }
    }
    
    /// Creates the view model.
    ///
    /// - Parameters:
    ///   - delete: The use case that deletes a luggage.
    ///   - get: The use case that reads the stored luggage.
    init(delete: any DeleteLuggageInputBoundary, get: any GetLuggageInputBoundary, getTrips: any GetTripInputBoundary) {
        self.deleteUseCase = delete
        self.getUseCase = get
        self.getTrips = getTrips
    }
    
    /// Stages `luggage` for deletion so the view presents a confirmation alert before removing it.
    ///
    /// - Parameter luggage: The luggage item selected by the user for deletion.
    func requestDelete(_ luggage: Luggage) async {
        do {
            let trips = try await getTrips.getTrip()
            
            let affectedTrips = trips.filter { trip in
                trip.luggageIDs.contains(luggage.id)
            }
            
            affectedTripsCount = affectedTrips.count
            
            luggageToDelete = luggage
            
        } catch {
            affectedTripsCount = 0
            luggageToDelete = nil
            errorMessage = "Não foi possível verificar as viagens que utilizam esta bagagem. Tente novamente."
            showErrorAlert = true
        }
    }
    
    /// Cancels the pending deletion and clears ``luggageToDelete`` without removing any item.
    func cancelDelete() {
        luggageToDelete = nil
    }
    
    /// Confirms deletion of ``luggageToDelete``, clears the pending state, and deletes the item.
    ///
    /// Does nothing when ``luggageToDelete`` is `nil`.
    func confirmDelete() async {
        guard let luggage = luggageToDelete else { return }
        await confirmDelete(luggage)
    }
    
    /// Confirms deletion of `luggage`, clears ``luggageToDelete``, and deletes the item.
    ///
    /// Passing the presented ``Luggage`` explicitly ensures the deletion executes even when
    /// SwiftUI clears ``isShowingDeleteConfirmation`` (and ``luggageToDelete``) before the
    /// asynchronous alert button `Task` begins running.
    ///
    /// - Parameter luggage: The luggage item confirmed for deletion.
    func confirmDelete(_ luggage: Luggage) async {
        luggageToDelete = nil
        await delete(luggage.id)
    }
    
    /// Deletes the luggage with the given identifier, updates the alert state, and reloads ``luggages``.
    ///
    /// All errors are handled internally: ``LuggageError/notFound`` and any other failure set
    /// ``errorMessage`` and ``showErrorAlert``; success removes the item immediately from
    /// ``luggages``, sets ``showSuccessAlert``, and triggers ``load()`` so the list stays
    /// synchronized.
    ///
    /// - Parameter id: The identifier of the luggage to delete.
    func delete(_ id: UUID) async {
        errorMessage = ""
        showSuccessAlert = false
        showErrorAlert = false
        do {
            try await deleteUseCase.deleteLuggage(id)
            luggages?.removeAll { $0.id == id }
            showSuccessAlert = true
            await load()
        } catch LuggageError.notFound {
            errorMessage = "Não foi possível deletar a sua bagagem."
            showErrorAlert = true
        } catch {
            errorMessage = "Ocorreu um erro inesperado ao deletar a bagagem."
            showErrorAlert = true
        }
    }
    
    /// Loads the luggage list shown by the view and publishes it in ``luggages``.
    ///
    /// On failure, ``luggages`` is set to an empty array only if it was still `nil` (so a failed
    /// refresh does not wipe previously loaded items) and the error alert is shown. An error message
    /// that is still on screen (for example a failed deletion) is not cleared by a successful load.
    func load() async {
        do {
            luggages = try await getUseCase.getAllLuggages() ?? []
            // Does not erase the message of an alert that is still visible.
            if !showErrorAlert { errorMessage = "" }
        } catch {
            if luggages == nil {
                luggages = []
            }
            errorMessage = "Não foi possível carregar as bagagens."
            showSuccessAlert = false
            showErrorAlert = true
        }
    }
}
