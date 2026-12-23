//
//  TripItemListViewModel.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 07/12/26.
//

import Foundation
import Observation

/// View model for the luggage items screen: listing, creation, quantity/check updates,
/// batch selection, deletion, and alert state.
///
/// It depends exclusively on the trip item input boundaries (``GetTripItemInputBoundary``,
/// ``CreateItemInputBoundary``, ``DeleteTripItemInputBoundary``, ``UpdateTripItemQuantityInputBoundary``,
/// and ``UpdateTripItemCheckedInputBoundary``), so it knows nothing about SwiftData or
/// repositories. Domain failures are reported through ``ItemsUseCaseError`` and translated into
/// user-facing messages here.
///
/// The screen reads the outbound list of ``luggage``. Return items are copies created when the
/// outbound checklist of a trip is closed, so showing them here would duplicate every row.
///
/// ## Loading state
///
/// ``items`` is `nil` until the first call to ``load()`` finishes. The view reads ``isLoading``,
/// ``isEmpty``, and ``emptyStateMessage`` to render the loading indicator, empty state, or item
/// list without duplicating presentation logic.
@MainActor
@Observable
final class TripItemListViewModel {

    // MARK: - Dependencies

    private let getUseCase: any GetTripItemInputBoundary
    private let createUseCase: (any CreateItemInputBoundary)?
    private let deleteUseCase: any DeleteTripItemInputBoundary
    private let updateQuantityUseCase: (any UpdateTripItemQuantityInputBoundary)?
    private let updateCheckedUseCase: (any UpdateTripItemCheckedInputBoundary)?
    private let getLuggageUseCase: (any GetLuggageInputBoundary)?
    private let targetLuggageID: UUID
    private let tripID: UUID?

    /// The luggage that owns the items, or `nil` while loading lazily by identifier.
    private(set) var luggage: Luggage?

    // MARK: - State

    /// The items shown on screen.
    ///
    /// `nil` means the first load has not finished yet; an empty array means it finished and there
    /// is nothing to show (including when the initial load failed).
    private(set) var items: [Items]?
    /// Whether a create or update operation is currently in progress.
    private(set) var isSaving = false
    /// Whether a deletion is currently in progress.
    private(set) var isDeleting = false

    /// Draft name typed by the user when adding a new item to ``luggage``.
    var newItemName = ""
    /// Draft quantity selected by the user for a new item (minimum 1).
    var newItemQuantity = 1
    /// Whether a newly added item should be marked as essential.
    var newItemIsEssential = false

    /// Identifiers marked for batch deletion.
    var selection: Set<UUID> = []

    // MARK: - Alerts

    /// Message shown by the success alert.
    var successMessage = ""
    /// Whether the success alert is visible.
    var showSuccessAlert = false
    /// Message shown by the error alert. Empty when there is no error.
    var errorMessage = ""
    /// Whether the error alert is visible.
    var showErrorAlert = false

    // MARK: - Initialization

    /// Creates the view model.
    ///
    /// - Parameters:
    ///   - luggage: The luggage whose items are managed.
    ///   - tripID: Optional trip identifier scoping item reads, creation, and deletion.
    ///   - get: The use case that reads the stored items.
    ///   - create: Optional use case that creates new items in the luggage.
    ///   - delete: The use case that deletes items (one or many).
    ///   - updateQuantity: Optional use case that updates an item's quantity.
    ///   - updateChecked: Optional use case that checks or unchecks an item.
    init(
        luggage: Luggage,
        tripID: UUID? = nil,
        get: any GetTripItemInputBoundary,
        create: (any CreateItemInputBoundary)? = nil,
        delete: any DeleteTripItemInputBoundary,
        updateQuantity: (any UpdateTripItemQuantityInputBoundary)? = nil,
        updateChecked: (any UpdateTripItemCheckedInputBoundary)? = nil
    ) {
        self.luggage = luggage
        self.targetLuggageID = luggage.id
        self.tripID = tripID
        self.getUseCase = get
        self.createUseCase = create
        self.deleteUseCase = delete
        self.updateQuantityUseCase = updateQuantity
        self.updateCheckedUseCase = updateChecked
        self.getLuggageUseCase = nil
    }

    /// Creates the view model when only the luggage identifier is known at navigation time.
    ///
    /// ``load()`` resolves ``luggage`` through `getLuggage` before fetching its items.
    ///
    /// - Parameters:
    ///   - luggageID: Identifier of the luggage whose items are managed.
    ///   - tripID: Optional trip identifier scoping item reads, creation, and deletion.
    ///   - getLuggage: Use case that loads the luggage metadata by identifier.
    ///   - get: The use case that reads the stored items.
    ///   - create: Optional use case that creates new items in the luggage.
    ///   - delete: The use case that deletes items (one or many).
    ///   - updateQuantity: Optional use case that updates an item's quantity.
    ///   - updateChecked: Optional use case that checks or unchecks an item.
    init(
        luggageID: UUID,
        tripID: UUID? = nil,
        getLuggage: any GetLuggageInputBoundary,
        get: any GetTripItemInputBoundary,
        create: (any CreateItemInputBoundary)? = nil,
        delete: any DeleteTripItemInputBoundary,
        updateQuantity: (any UpdateTripItemQuantityInputBoundary)? = nil,
        updateChecked: (any UpdateTripItemCheckedInputBoundary)? = nil
    ) {
        self.luggage = nil
        self.targetLuggageID = luggageID
        self.tripID = tripID
        self.getLuggageUseCase = getLuggage
        self.getUseCase = get
        self.createUseCase = create
        self.deleteUseCase = delete
        self.updateQuantityUseCase = updateQuantity
        self.updateCheckedUseCase = updateChecked
    }

    // MARK: - Derived state

    /// Whether the initial load is still in progress.
    var isLoading: Bool { items == nil }

    /// Whether there are no items to display.
    var isEmpty: Bool { (items ?? []).isEmpty }

    /// The luggage name, ready for the screen header.
    var luggageName: String { luggage?.name ?? "Itens da bagagem" }

    /// Formatted capacity label of ``luggage`` (for example, `"G - 70L"`).
    var luggageCapacityText: String { luggage?.liters.formattedLabel ?? "" }

    /// Items marked as essential, kept in the loaded order.
    var essentials: [Items] { (items ?? []).filter(\.isEssencial) }

    /// Items not marked as essential, kept in the loaded order.
    var regularItems: [Items] { (items ?? []).filter { !$0.isEssencial } }

    /// Sum of the quantities of every loaded item.
    var totalQuantity: Int { (items ?? []).reduce(0) { $0 + $1.quantity } }

    /// Number of loaded items currently marked as checked.
    var checkedCount: Int { (items ?? []).filter(\.isChecked).count }

    /// Human-readable summary of the total item count (for example, `"3 itens"`).
    var itemsSummaryText: String {
        switch totalQuantity {
        case 0:
            return "Nenhum item"
        case 1:
            return "1 item"
        default:
            return "\(totalQuantity) itens"
        }
    }

    /// Whether at least one item is selected for batch deletion.
    var isSelectionActive: Bool { !selection.isEmpty }

    /// How many items are currently selected.
    var selectedCount: Int { selection.count }

    /// Whether a new item can be added right now.
    var canAddItem: Bool {
        createUseCase != nil
            && !trimmedNewItemName.isEmpty
            && newItemQuantity > 0
            && !isSaving
            && !isDeleting
    }

    /// Whether the batch delete action can run right now.
    var canDeleteSelection: Bool { isSelectionActive && !isDeleting && !isSaving }

    /// Message displayed in the empty state: ``errorMessage`` when non-empty, or the default hint.
    var emptyStateMessage: String {
        errorMessage.isEmpty
            ? "Adicione itens para organizar o que vai levar nesta bagagem."
            : errorMessage
    }

    private var trimmedNewItemName: String {
        newItemName.trimmingCharacters(in: .whitespacesAndNewlines)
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
            if luggage == nil, let getLuggageUseCase {
                luggage = try await getLuggageUseCase.getLuggage(id: targetLuggageID)
            }
            let fetched = try await getUseCase.get(
                luggages: [targetLuggageID],
                tripID: tripID,
                isReturn: false
            )
            items = sorted(fetched)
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

    // MARK: - Creation & Updates

    /// Creates a new custom item in ``luggage`` using the current draft fields.
    ///
    /// All errors are handled internally and translated into ``errorMessage`` and
    /// ``showErrorAlert``. Resets draft inputs and publishes the new item only after persistence
    /// succeeds. Concurrent calls while ``isSaving`` or ``isDeleting`` is `true` are ignored.
    ///
    /// - Returns: `true` if the item was created successfully.
    @discardableResult
    func addItem() async -> Bool {
        guard !isSaving, !isDeleting, let createUseCase else { return false }

        isSaving = true
        defer { isSaving = false }

        resetAlerts()

        let request = CreateItemRequest(
            name: trimmedNewItemName,
            quantity: newItemQuantity,
            isEssencial: newItemIsEssential,
            isReturn: false,
            isCustom: true,
            luggageID: targetLuggageID,
            tripID: tripID
        )

        do {
            let response = try await createUseCase.execute(request)
            let created = Items(
                id: response.id,
                name: response.name,
                quantity: response.quantity,
                size: response.size,
                isEssencial: response.isEssencial,
                isChecked: false,
                isReturn: false,
                isCustom: true,
                luggageID: targetLuggageID,
                tripID: tripID
            )
            items = sorted((items ?? []) + [created])
            newItemName = ""
            newItemQuantity = 1
            newItemIsEssential = false
            successMessage = "Item adicionado à bagagem"
            showSuccessAlert = true
            return true
        } catch {
            errorMessage = message(for: error)
            showErrorAlert = true
            return false
        }
    }

    /// Updates the quantity of an existing item in ``luggage``.
    ///
    /// The local list changes only after the use case succeeds. All errors are handled internally.
    ///
    /// - Parameters:
    ///   - id: Identifier of the item to update.
    ///   - quantity: New quantity value.
    /// - Returns: `true` if the quantity was updated successfully.
    @discardableResult
    func setQuantity(_ id: UUID, _ quantity: Int) async -> Bool {
        guard !isSaving, !isDeleting, let updateQuantityUseCase else { return false }

        isSaving = true
        defer { isSaving = false }

        resetAlerts()
        do {
            try await updateQuantityUseCase.execute(id: id, quantity: quantity)
            if let index = items?.firstIndex(where: { $0.id == id }) {
                items?[index].quantity = quantity
                items?[index].isQuantityEdited = true
            }
            return true
        } catch {
            errorMessage = message(for: error)
            showErrorAlert = true
            return false
        }
    }

    /// Toggles the checked state of an item and persists the change.
    ///
    /// The local list changes only after the use case succeeds. All errors are handled internally.
    ///
    /// - Parameter item: Item to check or uncheck.
    /// - Returns: `true` if the checked state was updated successfully.
    @discardableResult
    func toggleChecked(_ item: Items) async -> Bool {
        guard !isSaving, !isDeleting, let updateCheckedUseCase else { return false }

        isSaving = true
        defer { isSaving = false }

        resetAlerts()
        let target = !item.isChecked
        do {
            try await updateCheckedUseCase.execute(id: item.id, isChecked: target)
            if let index = items?.firstIndex(where: { $0.id == item.id }) {
                items?[index].isChecked = target
            }
            return true
        } catch {
            errorMessage = message(for: error)
            showErrorAlert = true
            return false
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
    /// the screen. A call made while ``isDeleting`` or ``isSaving`` is `true` is ignored, which
    /// prevents duplicate deletions from repeated taps.
    private func remove(ids: [UUID]) async -> Bool {
        guard !ids.isEmpty, !isDeleting, !isSaving else { return false }

        isDeleting = true
        defer { isDeleting = false }

        resetAlerts()
        do {
            try await deleteUseCase.deleteTripItem(
                itemIds: ids,
                luggage: targetLuggageID,
                tripID: tripID
            )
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

    // MARK: - Helpers & Alerts

    private func sorted(_ list: [Items]) -> [Items] {
        list.sorted {
            $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
    }

    private func resetAlerts() {
        errorMessage = ""
        showErrorAlert = false
        successMessage = ""
        showSuccessAlert = false
    }

    private func message(for error: any Error) -> String {
        switch error {
        case ItemsUseCaseError.emptyName:
            return "O nome do item não pode ficar vazio."
        case ItemsUseCaseError.invalidQuantity:
            return "A quantidade deve ser maior que zero."
        case ItemsUseCaseError.emptyIds:
            return "Selecione pelo menos um item."
        case ItemsUseCaseError.notFound, ItemsUseCaseError.emptyLuggage:
            return "Bagagem não encontrada. Volte e tente novamente."
        case ItemsUseCaseError.emptyTrip:
            return "Viagem não encontrada."
        default:
            return "Ocorreu um erro inesperado ao processar os itens da bagagem."
        }
    }
}
