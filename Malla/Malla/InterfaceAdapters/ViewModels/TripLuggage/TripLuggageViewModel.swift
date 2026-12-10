//
//  TripLuggageViewModel.swift
//  Malla
//

import Foundation
import Observation

/// View model for managing a luggage assigned to a trip (loading, creating, updating, and deleting).
///
/// It depends exclusively on the trip luggage input boundaries (``CreateTripLuggageInputBoundary``,
/// ``UpdateTripLuggageInputBoundary``, ``DeleteTripLuggageInputBoundary``, and
/// ``GetTripLuggageInputBoundary``), so it has no direct knowledge of repositories, SwiftData,
/// or SwiftUI. Domain errors from ``TripLuggageUseCaseError`` are handled internally and translated
/// into user-facing alert messages.
///
/// ## Screen mode
///
/// The view model runs in *edit* mode when `existingLuggage` or `luggageID` is provided; otherwise
/// it runs in *create* mode. See ``isEditing``, ``screenTitle``, and ``submitButtonTitle``.
///
/// ## Duplicate submissions
///
/// While a persistence operation is in progress (``isSaving`` or ``isDeleting``), ``canSubmit``
/// and ``canDelete`` become `false` and concurrent calls to ``save()`` or ``delete()`` are ignored.
@MainActor
@Observable
final class TripLuggageViewModel {

    // MARK: Dependencies

    private let createUseCase: any CreateTripLuggageInputBoundary
    private let updateUseCase: any UpdateTripLuggageInputBoundary
    private let deleteUseCase: any DeleteTripLuggageInputBoundary
    private let getUseCase: any GetTripLuggageInputBoundary
    private let getTripsUseCase: (any GetTripInputBoundary)?
    private let luggageID: UUID?
    private let requestedTripID: UUID?

    // MARK: Editable & loaded state

    /// The luggage display name edited by the user.
    var name: String
    /// The selected luggage capacity in liters.
    var litersTotal: LitersModel
    /// Identifier of the trip associated with this luggage.
    var tripID: UUID?
    /// The domain items currently assigned to this trip luggage.
    var items: [Items]
    /// Draft name typed by the user to append a new item to ``items``.
    var newItemName: String = ""

    /// The last loaded or persisted ``TripLuggage``, or `nil` while creating or after deletion.
    private(set) var tripLuggage: TripLuggage?

    /// The loading state of the screen (`.loading` while fetching an existing luggage by id).
    private(set) var state: ScreenLoadState
    /// Whether a create or update request is currently running.
    private(set) var isSaving: Bool = false
    /// Whether a delete request is currently running.
    private(set) var isDeleting: Bool = false

    // MARK: Alert state

    /// Title shown by the error alert.
    var errorAlertTitle: String = "Algo deu errado"
    /// Message shown by the error alert. Empty when there is no active error.
    var errorMessage: String = ""
    /// Whether the error alert is visible.
    var showErrorAlert: Bool = false
    /// Message shown by the success alert after saving or deleting.
    var successMessage: String = ""
    /// Whether the success alert is visible.
    var showSuccessAlert: Bool = false

    // MARK: Initialization

    /// Creates the view model.
    ///
    /// - Parameters:
    ///   - create: Use case boundary that creates a trip luggage.
    ///   - update: Use case boundary that updates an existing trip luggage.
    ///   - delete: Use case boundary that deletes trip luggages.
    ///   - get: Use case boundary that fetches a trip luggage by identifier.
    ///   - getTrips: Optional use case boundary used by ``load()`` to resolve a trip when
    ///     creating a luggage from `tripID`.
    ///   - existingLuggage: An already-loaded ``TripLuggage`` to edit, or `nil` when creating or
    ///     loading lazily by `luggageID`.
    ///   - luggageID: Identifier of a trip luggage to load with ``load()`` when `existingLuggage`
    ///     is not yet available.
    ///   - tripID: Identifier of the trip associated with a newly created luggage. When `getTrips`
    ///     is provided, ``load()`` validates that the trip exists before enabling the form.
    init(
        create: any CreateTripLuggageInputBoundary,
        update: any UpdateTripLuggageInputBoundary,
        delete: any DeleteTripLuggageInputBoundary,
        get: any GetTripLuggageInputBoundary,
        getTrips: (any GetTripInputBoundary)? = nil,
        existingLuggage: TripLuggage? = nil,
        luggageID: UUID? = nil,
        tripID: UUID? = nil
    ) {
        self.createUseCase = create
        self.updateUseCase = update
        self.deleteUseCase = delete
        self.getUseCase = get
        self.getTripsUseCase = getTrips
        self.tripLuggage = existingLuggage
        self.luggageID = luggageID ?? existingLuggage?.id
        self.requestedTripID = tripID

        self.name = existingLuggage?.name ?? ""
        self.litersTotal = existingLuggage?.litersTotal ?? .l
        self.tripID = existingLuggage?.tripID ?? (getTrips == nil ? tripID : nil)
        self.items = existingLuggage?.items ?? []

        let needsLuggageLoad = luggageID != nil && existingLuggage == nil
        let needsTripLoad = luggageID == nil && existingLuggage == nil && getTrips != nil && tripID != nil
        self.state = (needsLuggageLoad || needsTripLoad) ? .loading : .ready
    }

    // MARK: Derived presentation state

    /// Whether the initial fetch of an existing trip luggage is still in progress.
    var isLoading: Bool { state == .loading }

    /// Whether the view model is editing an existing trip luggage (`true`) or creating a new one (`false`).
    var isEditing: Bool { tripLuggage != nil || luggageID != nil }

    /// Navigation title ready for display in the view.
    var screenTitle: String {
        isEditing ? "Editar Bagagem da Viagem" : "Nova Bagagem da Viagem"
    }

    /// Primary submit button title ready for display in the view.
    var submitButtonTitle: String {
        isEditing ? "Salvar Alterações" : "Adicionar Bagagem"
    }

    /// Inline validation error for ``name`` when it contains emojis or special characters, or `nil` otherwise.
    var nameErrorMessage: String? {
        switch LuggageNameValidator.validate(name) {
        case .invalidCharacters:
            return LuggageError.invalidCharacters.errorDescription
        case .valid, .empty:
            return nil
        }
    }

    /// Whether ``name`` currently fails character validation.
    var hasNameError: Bool {
        nameErrorMessage != nil
    }

    /// Whether the current form values satisfy all domain prerequisites for submission.
    var isValid: Bool {
        let hasValidName: Bool
        if case .valid = LuggageNameValidator.validate(name) {
            hasValidName = true
        } else {
            hasValidName = false
        }
        let hasTrip = tripID != nil
        let hasValidItems = isEditing || !items.isEmpty
        return hasValidName && hasTrip && hasValidItems
    }

    /// Whether the primary submit button should be enabled right now.
    var canSubmit: Bool {
        !trimmedName.isEmpty && tripID != nil && (isEditing || !items.isEmpty) && !isSaving && !isDeleting && !isLoading
    }

    /// Whether the delete action is available right now.
    var canDelete: Bool {
        isEditing && !isSaving && !isDeleting && !isLoading
    }

    /// Whether there are currently no items associated with this trip luggage.
    var isEmptyItems: Bool { items.isEmpty }

    /// Message displayed in the empty-items state: ``errorMessage`` when non-empty, or the default hint.
    var emptyItemsMessage: String {
        errorMessage.isEmpty
            ? "Nenhum item selecionado para esta bagagem."
            : errorMessage
    }

    /// Formatted capacity label ready for display (for example, `"G - 70L"`).
    var litersSummaryText: String {
        litersTotal.formattedLabel
    }

    /// Formatted item counter label ready for display (for example, `"3 itens"`).
    var itemsCountText: String {
        switch items.count {
        case 0:
            return "Nenhum item"
        case 1:
            return "1 item"
        default:
            return "\(items.count) itens"
        }
    }

    /// Whether the draft item name is non-empty and ready to be appended.
    var canAddItem: Bool {
        !newItemName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: Actions

    /// Loads the trip luggage identified by `luggageID`, or resolves the owning trip when opened
    /// in create mode with `tripID`.
    ///
    /// Does nothing when the required initial data is already available. Sets ``state`` to
    /// `.notFound` if no matching record exists or if fetching fails.
    func load() async {
        if let id = luggageID, tripLuggage == nil {
            resetAlerts()
            state = .loading

            do {
                guard let found = try await getUseCase.get(id: id) else {
                    state = .notFound
                    return
                }
                apply(found)
                state = .ready
            } catch {
                state = .notFound
                show(error)
            }
            return
        }

        guard let targetTripID = requestedTripID, tripID == nil else { return }
        resetAlerts()
        state = .loading

        do {
            let trips = try await getTripsUseCase?.getTrip() ?? []
            guard let foundTrip = trips.first(where: { $0.id == targetTripID }) else {
                state = .notFound
                return
            }
            tripID = foundTrip.id
            state = .ready
        } catch {
            state = .notFound
            show(error)
        }
    }

    /// Single entry point for saving the trip luggage from the current editable properties.
    ///
    /// Creates a new ``TripLuggage`` when in create mode, or updates the existing one when in edit
    /// mode. When ``hasNameError`` is `true`, persistence is blocked and the error alert state
    /// (``errorAlertTitle``, ``errorMessage``, and ``showErrorAlert``) is published.
    /// Persistence and other domain errors are caught internally and published through
    /// ``errorAlertTitle``, ``errorMessage``, and ``showErrorAlert``. Concurrent calls while
    /// ``isSaving`` or ``isDeleting`` is `true` are ignored.
    ///
    /// - Returns: `true` if the trip luggage was persisted successfully; otherwise `false`.
    @discardableResult
    func save() async -> Bool {
        guard !isSaving, !isDeleting else { return false }
        isSaving = true
        defer { isSaving = false }
        resetAlerts()

        if hasNameError {
            errorAlertTitle = "Nome inválido"
            errorMessage = nameErrorMessage
                ?? LuggageError.invalidCharacters.errorDescription
                ?? "O nome da mala não pode conter emojis ou caracteres especiais."
            showErrorAlert = true
            return false
        }

        guard let currentTripID = tripID else {
            show(TripLuggageUseCaseError.emptyTrip)
            return false
        }

        if let id = tripLuggage?.id ?? luggageID {
            return await performUpdate(id: id, tripID: currentTripID)
        }
        return await performCreate(tripID: currentTripID)
    }

    /// Deletes the current trip luggage and clears local state on success.
    ///
    /// All errors are caught internally and published through ``errorMessage`` and
    /// ``showErrorAlert``. Concurrent calls while ``isSaving`` or ``isDeleting`` is `true` are ignored.
    ///
    /// - Returns: `true` if the trip luggage was deleted; otherwise `false`.
    @discardableResult
    func delete() async -> Bool {
        guard !isSaving, !isDeleting else { return false }
        isDeleting = true
        defer { isDeleting = false }
        resetAlerts()

        guard let id = tripLuggage?.id ?? luggageID else {
            show(TripLuggageUseCaseError.emptyIds)
            return false
        }

        do {
            try await deleteUseCase.delete(DeleteTripLuggageRequest(ids: [id]))
            tripLuggage = nil
            items = []
            successMessage = "Bagagem da viagem excluída com sucesso."
            showSuccessAlert = true
            return true
        } catch {
            show(error)
            return false
        }
    }

    /// Appends a new item built from ``newItemName`` and clears the draft field.
    ///
    /// Blank names are ignored.
    func commitNewItem() {
        let cleanName = newItemName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { return }
        addItem(
            Items(
                id: UUID(),
                name: cleanName,
                quantity: 1,
                isEssencial: false,
                isCustom: true,
                luggageID: tripLuggage?.id ?? luggageID,
                tripID: tripID
            )
        )
        newItemName = ""
    }

    /// Appends an item to ``items`` if an item with the same identifier is not already present.
    ///
    /// - Parameter item: Domain item to associate with this trip luggage.
    func addItem(_ item: Items) {
        guard !items.contains(where: { $0.id == item.id }) else { return }
        items.append(item)
    }

    /// Removes the item matching `id` from ``items``.
    ///
    /// - Parameter id: Identifier of the item to remove.
    func removeItem(id: UUID) {
        items.removeAll { $0.id == id }
    }

    // MARK: Private helpers

    private func performCreate(tripID: UUID) async -> Bool {
        let newID = UUID()
        let request = CreateTripLuggageRequest(
            id: newID,
            name: trimmedName,
            litersTotal: litersTotal,
            tripID: tripID,
            items: items
        )

        do {
            let response = try await createUseCase.create(request)
            let created = TripLuggage(
                id: response.id,
                name: response.name,
                litersTotal: response.litersTotal,
                tripID: response.tripID,
                items: response.items
            )
            apply(created)
            successMessage = "Bagagem adicionada à viagem com sucesso."
            showSuccessAlert = true
            return true
        } catch {
            show(error)
            return false
        }
    }

    private func performUpdate(id: UUID, tripID: UUID) async -> Bool {
        let request = UpdateTripLuggageRequest(
            id: id,
            name: trimmedName,
            litersTotal: litersTotal,
            tripID: tripID,
            items: items
        )

        do {
            let response = try await updateUseCase.update(request)
            let updated = TripLuggage(
                id: response.id,
                name: response.name,
                litersTotal: response.litersTotal,
                tripID: response.tripID,
                items: response.items
            )
            apply(updated)
            successMessage = "Bagagem da viagem atualizada com sucesso."
            showSuccessAlert = true
            return true
        } catch {
            show(error)
            return false
        }
    }

    private func apply(_ luggage: TripLuggage) {
        tripLuggage = luggage
        name = luggage.name
        litersTotal = luggage.litersTotal
        tripID = luggage.tripID
        items = luggage.items
    }

    private func resetAlerts() {
        errorAlertTitle = "Algo deu errado"
        errorMessage = ""
        showErrorAlert = false
        successMessage = ""
        showSuccessAlert = false
    }

    private func show(_ error: any Error) {
        errorAlertTitle = (error as? LuggageError == .invalidCharacters)
            ? "Nome inválido"
            : "Algo deu errado"
        switch error {
        case TripLuggageUseCaseError.emptyName:
            errorMessage = "Preencha o nome da bagagem."
        case LuggageError.invalidCharacters:
            errorMessage = LuggageError.invalidCharacters.errorDescription
                ?? "O nome da mala não pode conter emojis ou caracteres especiais."
        case TripLuggageUseCaseError.invalidLiters:
            errorMessage = "A capacidade em litros deve ser maior que zero."
        case TripLuggageUseCaseError.emptyTrip:
            errorMessage = "Selecione uma viagem válida para esta bagagem."
        case TripLuggageUseCaseError.emptyItems:
            errorMessage = "Selecione ao menos um item para adicionar à bagagem."
        case TripLuggageUseCaseError.notFound:
            errorMessage = "Bagagem da viagem não encontrada."
        case TripLuggageUseCaseError.emptyIds:
            errorMessage = "Nenhuma bagagem foi informada para exclusão."
        default:
            errorMessage = "Ocorreu um erro inesperado. Tente novamente."
        }
        showErrorAlert = true
    }
}
