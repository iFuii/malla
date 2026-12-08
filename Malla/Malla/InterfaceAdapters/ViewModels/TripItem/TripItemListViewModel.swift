//
//  TripItemListViewModel.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 07/12/26.
//

import Foundation
import Observation

/// View model for the luggage items screen: listing, selection and deletion.
///
/// It depends only on the item input boundaries (``GetTripItenBoundary`` and
/// ``DeleteTripItemBoundary``), so it knows nothing about SwiftData or repositories. Domain
/// failures are reported through ``ItemsUseCaseError`` and translated into user-facing messages
/// here.
///
/// The screen reads the outbound list of the luggage. Return items are copies created when the
/// outbound checklist of a trip is closed, so showing them here would duplicate every row.
///
/// ## Loading state
///
/// ``items`` is `nil` until the first call to ``load()`` finishes. The view reads ``isLoading``,
/// ``isEmpty`` and ``emptyStateMessage`` to render the loading indicator, empty state or item list
/// without duplicating presentation logic.
@Observable
final class TripItemListViewModel {

    private let getUseCase: any GetTripItenBoundary
    private let deleteUseCase: any DeleteTripItemBoundary

    /// The luggage that owns the items. Also the deletion target.
    let luggage: Luggage

    /// The items shown on screen.
    ///
    /// `nil` means the first load has not finished yet; an empty array means it finished and there
    /// is nothing to show (including when the initial load failed).
    private(set) var items: [Items]?
    /// Whether a deletion is in progress.
    private(set) var isDeleting = false

    /// Identifiers marked for batch deletion.
    var selection: Set<UUID> = []

    /// Message shown by the success alert.
    var successMessage = ""
    /// Whether the success alert is visible.
    var showSuccessAlert = false
    /// Message shown by the error alert. Empty when there is no error.
    var errorMessage = ""
    /// Whether the error alert is visible.
    var showErrorAlert = false

    /// Creates the view model.
    ///
    /// - Parameters:
    ///   - luggage: The luggage whose items are listed.
    ///   - get: The use case that reads the stored items.
    ///   - delete: The use case that deletes items (one or many).
    init(
        luggage: Luggage,
        get: any GetTripItenBoundary,
        delete: any DeleteTripItemBoundary
    ) {
        self.luggage = luggage
        self.getUseCase = get
        self.deleteUseCase = delete
    }

    // MARK: - Derived state

    /// Whether the initial load is still in progress.
    var isLoading: Bool { items == nil }

    /// Whether there are no items to display.
    var isEmpty: Bool { (items ?? []).isEmpty }

    /// The luggage name, ready for the screen header.
    var luggageName: String { luggage.name }

    /// Items marked as essential, kept in the loaded order.
    var essentials: [Items] { (items ?? []).filter(\.isEssencial) }

    /// Items not marked as essential, kept in the loaded order.
    var regularItems: [Items] { (items ?? []).filter { !$0.isEssencial } }

    /// Sum of the quantities of every item.
    var totalQuantity: Int { (items ?? []).reduce(0) { $0 + $1.quantity } }

    /// Whether at least one item is selected.
    var isSelectionActive: Bool { !selection.isEmpty }

    /// How many items are selected.
    var selectedCount: Int { selection.count }

    /// Whether the batch delete action can run right now.
    var canDeleteSelection: Bool { isSelectionActive && !isDeleting }

    /// Message displayed in the empty state: ``errorMessage`` when non-empty, or the default hint.
    var emptyStateMessage: String {
        errorMessage.isEmpty
            ? "Adicione itens para organizar o que vai levar nesta bagagem."
            : errorMessage
    }

    // MARK: - Loading

    /// Loads the items of ``luggage`` and publishes them in ``items``.
    ///
    /// On failure, ``items`` is set to an empty array only if it was still `nil` (so a failed
    /// refresh does not wipe previously loaded items) and the error alert is shown. An error
    /// message that is still on screen (for example a failed deletion) is not cleared by a
    /// successful load.
    func load() async {
        do {
            let fetched = try await getUseCase.get(luggages: [luggage.id], isReturn: false)
            items = fetched.sorted {
                $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
            // Drops selections of items that no longer exist.
            selection.formIntersection(Set(fetched.map(\.id)))
            if !showErrorAlert { errorMessage = "" }
        } catch {
            if items == nil {
                items = []
            }
            errorMessage = message(for: error)
            showSuccessAlert = false
            showErrorAlert = true
        }
    }

    // MARK: - Selection

    /// Toggles the selection of the item with the given identifier.
    func toggleSelection(_ id: UUID) {
        if selection.contains(id) {
            selection.remove(id)
        } else {
            selection.insert(id)
        }
    }

    /// Selects every loaded item.
    func selectAll() {
        selection = Set((items ?? []).map(\.id))
    }

    /// Clears the current selection.
    func clearSelection() {
        selection.removeAll()
    }

    // MARK: - Deletion

    /// Deletes a single item and updates the alert state.
    ///
    /// - Returns: `true` if the item was deleted.
    @discardableResult
    func delete(_ id: UUID) async -> Bool {
        await remove(ids: [id])
    }

    /// Deletes every selected item in a single use case call.
    ///
    /// - Returns: `true` if the items were deleted.
    @discardableResult
    func deleteSelected() async -> Bool {
        let ids = Array(selection)
        guard !ids.isEmpty else { return false }
        return await remove(ids: ids)
    }

    /// Removes the given items and publishes the result.
    ///
    /// The list only changes after the use case succeeds, so a failure never removes an item from
    /// the screen. A call made while ``isDeleting`` is `true` is ignored, which prevents duplicate
    /// deletions from repeated taps.
    private func remove(ids: [UUID]) async -> Bool {
        guard !ids.isEmpty, !isDeleting else { return false }

        isDeleting = true
        defer { isDeleting = false }

        resetAlerts()
        do {
            try await deleteUseCase.deleteTripItem(itemIds: ids, luggege: luggage.id)
            items = (items ?? []).filter { !ids.contains($0.id) }
            selection.subtract(ids)
            successMessage = ids.count > 1
                ? "Itens removidos da bagagem"
                : "Item removido da bagagem"
            showSuccessAlert = true
            return true
        } catch {
            errorMessage = message(for: error)
            showErrorAlert = true
            return false
        }
    }

    // MARK: - Alerts

    private func resetAlerts() {
        errorMessage = ""
        showErrorAlert = false
        successMessage = ""
        showSuccessAlert = false
    }

    private func message(for error: any Error) -> String {
        switch error {
        case ItemsUseCaseError.emptyIds:
            "Selecione pelo menos um item."
        case ItemsUseCaseError.notFound, ItemsUseCaseError.emptyLuggage:
            "Bagagem não encontrada. Volte e tente novamente."
        default:
            "Não foi possível carregar os itens da bagagem."
        }
    }
}
