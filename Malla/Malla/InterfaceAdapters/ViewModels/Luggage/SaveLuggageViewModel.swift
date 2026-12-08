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
/// ``save()`` is the entry point used by the view and delegates to ``saveLuggage(_:_:_:)`` or
/// ``updateLuggage(_:_:_:_:)``, which sanitize the input before calling the use cases.
///
/// ## Screen mode
///
/// The screen is in *edit* mode when `existingItem` or `luggageID` is provided; otherwise it
/// is in *create* mode. See ``isEditing`` and ``screenTitle``.
///
/// ## Duplicate submissions
///
/// While a save is in progress ``isSaving`` is `true`, the view disables the save button, and
/// a second call is ignored. This prevents repeated taps from creating duplicate luggage.
@Observable
class SaveLuggageViewModel {

    private let update: any UpdateLuggageInputBoundary
    private let create: any CreateLuggageInputBoundary
    private let get: (any GetLuggageInputBoundary)?
    private var existingItem: Luggage?
    private let luggageID: UUID?

    /// The luggage name typed by the user (sanitized with `.onlyText` when saving).
    var name: String
    /// The selected luggage size.
    var liters: LitersModel
    /// The selected luggage type.
    var type: LuggageType
    /// The occupation as text (sanitized with `.onlyNumbers` when saving).
    var occupation: String

    /// The loading state of the form (`.loading` while an existing luggage is being fetched).
    private(set) var state: ScreenLoadState
    /// Message shown by the error alert.
    var errorMessage: String = ""
    /// Whether the error alert is visible.
    var showError: Bool = false
    /// Message shown by the success alert.
    var sucessMessage: String = ""
    /// Whether the success alert is visible.
    var showSucess: Bool = false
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

    /// Whether the form can be submitted (the sanitized name is not empty).
    var isValid: Bool {
        !cleanName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var cleanName: String { name.replaceTo(by: .onlyText) }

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

    /// View entry point: creates or updates depending on the screen mode.
    ///
    /// - Returns: `true` if the luggage was saved.
    @discardableResult
    func save() async -> Bool {
        if let id = existingItem?.id ?? luggageID {
            return await updateLuggage(id, name, liters, occupation) != nil
        }
        return await saveLuggage(name, liters, occupation) != nil
    }

    // MARK: Create / update (sanitization before the use cases)

    /// Creates a luggage after sanitizing the input.
    ///
    /// The name keeps only text (`.onlyText`) and the occupation only numbers (`.onlyNumbers`).
    /// On success it sets ``sucessMessage`` and ``showSucess``; on failure it sets
    /// ``errorMessage`` and ``showError``. A call made while ``isSaving`` is `true` is ignored.
    ///
    /// - Parameters:
    ///   - name: The raw name typed by the user.
    ///   - liters: The luggage size.
    ///   - occupation: The raw occupation text.
    /// - Returns: The identifier of the created luggage, or `nil` if it was not created.
    func saveLuggage(_ name: String, _ liters: LitersModel, _ occupation: String) async -> UUID? {
        guard !isSaving else { return nil }
        isSaving = true
        defer { isSaving = false }
        resetAlerts()
        do {
            let correctOccupation = occupation.replaceTo(by: .onlyNumbers).toDouble() ?? 0.0
            let correctName = name.replaceTo(by: .onlyText)

            let luggage = CreateLuggageRequest(name: correctName, liters: liters,
                                               occupation: correctOccupation, type: type)
            let response = try await create.createLuggage(luggage: luggage)

            sucessMessage = "Bagagem criada com sucesso"
            showSucess = true
            return response.id
        } catch {
            show(error)
            return nil
        }
    }

    /// Updates an existing luggage after sanitizing the input.
    ///
    /// Same sanitization and alert behavior as ``saveLuggage(_:_:_:)``. A call made while
    /// ``isSaving`` is `true` is ignored.
    ///
    /// - Parameters:
    ///   - id: The identifier of the luggage to update.
    ///   - name: The raw name typed by the user.
    ///   - liters: The luggage size.
    ///   - occupation: The raw occupation text.
    /// - Returns: The identifier of the updated luggage, or `nil` if it was not updated.
    func updateLuggage(_ id: UUID, _ name: String, _ liters: LitersModel, _ occupation: String) async -> UUID? {
        guard !isSaving else { return nil }
        isSaving = true
        defer { isSaving = false }
        resetAlerts()
        do {
            let correctOccupation = occupation.replaceTo(by: .onlyNumbers).toDouble() ?? 0.0
            let correctName = name.replaceTo(by: .onlyText)

            let luggage = UpdateLuggageRequest(id: id, name: correctName, liters: liters,
                                               occupation: correctOccupation, type: type)
            let updated = try await update.updateLuggage(luggage: luggage)

            sucessMessage = "Bagagem atualizada com sucesso"
            showSucess = true
            return updated.id
        } catch {
            show(error)
            return nil
        }
    }

    // MARK: Alerts

    private func resetAlerts() {
        errorMessage = ""
        showError = false
        sucessMessage = ""
        showSucess = false
    }

    private func show(_ error: any Error) {
        switch error {
        case LuggageError.emptyName:
            errorMessage = "Preencha o nome da sua bagagem"
        case LuggageError.emptyLitters:
            errorMessage = "Preencha a quantidade de litros da sua bagagem"
        default:
            errorMessage = "Ocorreu um erro inesperado, tente novamente"
        }
        showError = true
    }
}
