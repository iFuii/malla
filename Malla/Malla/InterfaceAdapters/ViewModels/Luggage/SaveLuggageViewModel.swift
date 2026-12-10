//
//  SaveLuggageViewModel.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 03/12/26.
//
import Foundation
import Observation

/// View model for the "New Luggage" / "Edit Luggage" form.
///
/// It depends only on the luggage input boundaries (``CreateLuggageInputBoundary``,
/// ``UpdateLuggageInputBoundary`` and, optionally, ``GetLuggageInputBoundary``).
/// ``save()`` is the single entry point used to create or update a luggage from the form
/// properties, validating ``name`` with ``LuggageNameValidator`` and sanitizing ``occupation``
/// before calling the corresponding use case.
///
/// ## Screen mode
///
/// The screen is in *edit* mode when `existingItem` or `luggageID` is provided; otherwise it
/// is in *create* mode. See ``isEditing``, ``screenTitle``, and ``submitButtonTitle``.
///
/// ## Duplicate submissions
///
/// While a save is in progress ``isSaving`` is `true`, ``canSubmit`` becomes `false` so the
/// view disables the submit button, and a second call is ignored. This prevents repeated taps
/// from creating duplicate luggage.
@MainActor
@Observable
final class SaveLuggageViewModel {

    private let update: any UpdateLuggageInputBoundary
    private let create: any CreateLuggageInputBoundary
    private let get: (any GetLuggageInputBoundary)?
    private var existingItem: Luggage?
    private let luggageID: UUID?

    /// The luggage name typed by the user (validated with ``LuggageNameValidator``).
    var name: String
    /// The selected luggage size.
    var liters: LitersModel
    /// The selected luggage type.
    var type: LuggageType
    /// The occupation as text (sanitized with `.onlyNumbers` when saving).
    var occupation: String

    /// The loading state of the form (`.loading` while an existing luggage is being fetched).
    private(set) var state: ScreenLoadState
    /// Title shown by the error alert.
    var errorAlertTitle: String = "Algo deu errado"
    /// Message shown by the error alert.
    var errorMessage: String = ""
    /// Whether the error alert is visible.
    var showError: Bool = false
    /// Message shown by the success alert.
    var successMessage: String = ""
    /// Whether the success alert is visible.
    var showSuccess: Bool = false
    /// Whether a save is currently in progress.
    private(set) var isSaving: Bool = false

    /// The form has no occupation field, but the use case rejects an occupation of zero or less.
    /// New luggage uses this value; when editing, the existing occupation is kept.
    static let defaultOccupation: Double = 1.0

    /// Creates the view model.
    ///
    /// - Parameters:
    ///   - update: The use case that updates a luggage.
    ///   - create: The use case that creates a luggage.
    ///   - existingItem: The luggage being edited, or `nil` to create a new one.
    ///   - luggageID: The identifier of a luggage to load with ``load()`` when
    ///     `existingItem` is not available yet.
    ///   - get: The use case used by ``load()``. Only needed when `luggageID` is provided.
    init(update: any UpdateLuggageInputBoundary,
         create: any CreateLuggageInputBoundary,
         existingItem: Luggage?,
         luggageID: UUID? = nil,
         get: (any GetLuggageInputBoundary)? = nil) {
        self.update = update
        self.create = create
        self.get = get
        self.existingItem = existingItem
        self.luggageID = luggageID ?? existingItem?.id

        self.name = existingItem?.name ?? ""
        self.liters = existingItem?.liters ?? .l
        self.type = existingItem?.type ?? .rodinhas
        self.occupation = String(existingItem?.occupation ?? Self.defaultOccupation)

        // Only loads when opened by id and the object is not available yet.
        self.state = (luggageID != nil && existingItem == nil) ? .loading : .ready
    }

    /// `true` when editing. `existingItem` defines the mode; `luggageID` covers the interval
    /// before ``load()`` finishes.
    var isEditing: Bool { existingItem != nil || luggageID != nil }

    /// The navigation title for the current mode.
    var screenTitle: String {
        isEditing ? "Editar Bagagem" : "Nova Bagagem"
    }

    /// The primary action button title for the current mode.
    var submitButtonTitle: String {
        isEditing ? "Salvar Alterações" : "Salvar Bagagem"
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

    /// Whether the form fields are valid (``name`` satisfies ``LuggageNameValidator``).
    var isValid: Bool {
        if case .valid = LuggageNameValidator.validate(name) {
            return true
        }
        return false
    }

    /// Whether the form can be submitted right now (non-empty name and no save in progress).
    var canSubmit: Bool {
        !trimmedName.isEmpty && !isSaving
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: Load / save (used by the view)

    /// Loads the luggage identified by `luggageID` into the form fields.
    ///
    /// Does nothing when creating or when `existingItem` was already provided. Sets ``state``
    /// to `.notFound` if the luggage does not exist or reading fails.
    func load() async {
        guard let id = luggageID, existingItem == nil else { return }
        state = .loading
        do {
            guard let luggage = try await get?.getLuggage(id: id) else {
                state = .notFound
                return
            }
            existingItem = luggage
            name = luggage.name
            liters = luggage.liters
            type = luggage.type
            occupation = String(luggage.occupation)
            state = .ready
        } catch {
            state = .notFound
        }
    }

    /// View entry point: creates or updates a luggage from the current form properties.
    ///
    /// Reads ``name``, ``liters``, ``type``, and ``occupation`` directly from this view model,
    /// blocking persistence when ``hasNameError`` is `true` (publishing ``errorAlertTitle``,
    /// ``errorMessage``, and ``showError``) and sanitizing ``occupation`` (`.onlyNumbers`) before
    /// calling the use case. On success it sets ``successMessage`` and ``showSuccess``; on failure
    /// it sets ``errorAlertTitle``, ``errorMessage``, and ``showError``. A call made while
    /// ``isSaving`` is `true` is ignored.
    ///
    /// - Returns: `true` if the luggage was saved.
    @discardableResult
    func save() async -> Bool {
        guard !isSaving else { return false }
        resetAlerts()
        if hasNameError {
            errorAlertTitle = "Nome inválido"
            errorMessage = nameErrorMessage
                ?? LuggageError.invalidCharacters.errorDescription
                ?? "O nome da mala não pode conter emojis ou caracteres especiais."
            showError = true
            return false
        }
        if let id = existingItem?.id ?? luggageID {
            return await updateLuggage(id)
        }
        return await saveLuggage()
    }

    // MARK: Create / update

    private func saveLuggage() async -> Bool {
        guard !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }
        resetAlerts()
        do {
            let correctOccupation = occupation.replaceTo(by: .onlyNumbers).toDouble() ?? 0.0
            let luggage = CreateLuggageRequest(name: trimmedName, liters: liters,
                                               occupation: correctOccupation, type: type)
            _ = try await create.createLuggage(luggage: luggage)

            successMessage = "Bagagem criada com sucesso"
            showSuccess = true
            return true
        } catch {
            show(error)
            return false
        }
    }

    private func updateLuggage(_ id: UUID) async -> Bool {
        guard !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }
        resetAlerts()
        do {
            let correctOccupation = occupation.replaceTo(by: .onlyNumbers).toDouble() ?? 0.0
            let luggage = UpdateLuggageRequest(id: id, name: trimmedName, liters: liters,
                                               occupation: correctOccupation, type: type)
            _ = try await update.updateLuggage(luggage: luggage)

            successMessage = "Bagagem atualizada com sucesso"
            showSuccess = true
            return true
        } catch {
            show(error)
            return false
        }
    }

    // MARK: Alerts

    private func resetAlerts() {
        errorAlertTitle = "Algo deu errado"
        errorMessage = ""
        showError = false
        successMessage = ""
        showSuccess = false
    }

    private func show(_ error: any Error) {
        errorAlertTitle = (error as? LuggageError == .invalidCharacters)
            ? "Nome inválido"
            : "Algo deu errado"
        switch error {
        case LuggageError.emptyName:
            errorMessage = "Preencha o nome da sua bagagem"
        case LuggageError.invalidCharacters:
            errorMessage = LuggageError.invalidCharacters.errorDescription
                ?? "O nome da mala não pode conter emojis ou caracteres especiais."
        case LuggageError.emptyLitters:
            errorMessage = "Preencha a quantidade de litros da sua bagagem"
        case LuggageError.InvalidOccupation:
            errorMessage = "Preencha uma ocupação válida para a sua bagagem"
        default:
            errorMessage = "Ocorreu um erro inesperado, tente novamente"
        }
        showError = true
    }
}
