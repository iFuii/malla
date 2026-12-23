//
//  ChecklistViewModel.swift
//  Malla
//

import Foundation
import Observation

/// Manages one packing checklist for the trip displayed in ``TripDetailView``.
///
/// ``activeItems`` contains the items from all bags. ``items`` filters them by the
/// selected bag, while ``isChecklistCompleted`` considers the whole checklist.
/// Checkmarks save immediately. The pencil starts a draft committed only on confirmation.
@MainActor
@Observable
final class ChecklistViewModel {

    /// The trip being edited, or `nil` until it is loaded.
    private(set) var trip: Trip?
    /// The loading state of the screen.
    private(set) var state: ScreenLoadState = .loading
    /// A user-facing message for the last failure, or `nil` when there is none.
    private(set) var errorMessage: String?
    /// All registered luggage.
    private(set) var luggage: [Luggage] = []
    /// The luggage (tab) selected in the chip selector.
    var selectedLuggageID: UUID?

    /// All checklist items belonging to the current trip.
    private(set) var activeItems: [Items] = []
    
    private struct EditSession {
        let trip: Trip
        let selectedBag: UUID?
        let initialItems: [Items]
        var additionalItems: [Items] = []
        var detached: [UUID: [Items]] = [:]
    }

    private var session: EditSession?
    var isEditing: Bool { session != nil }

    private let saveEdits: any SaveChecklistEditsInputBoundary
    private let tripID: UUID
    private let getTrips: any GetTripInputBoundary
    private let updateTrip: any UpdateTripInputBoundary
    private let getLuggage: any GetLuggageInputBoundary
    private let getTripItems: any GetTripItemInputBoundary
    private let createTripItem: any CreateItemInputBoundary
    private let deleteTripItem: any DeleteTripItemInputBoundary
    private let updateQuantity: any UpdateTripItemQuantityInputBoundary
    private let updateChecked: any UpdateTripItemCheckedInputBoundary
    private let calculateLuggageOccupation: CalculateLuggageOccupationUseCase
    private let evaluateLuggageCapacity: EvaluateLuggageCapacityUseCase

    init(
        tripID: UUID,
        getTrips: any GetTripInputBoundary,
        updateTrip: any UpdateTripInputBoundary,
        getLuggage: any GetLuggageInputBoundary,
        getTripItems: any GetTripItemInputBoundary,
        createTripItem: any CreateItemInputBoundary,
        deleteTripItem: any DeleteTripItemInputBoundary,
        updateQuantity: any UpdateTripItemQuantityInputBoundary,
        updateChecked: any UpdateTripItemCheckedInputBoundary,
        saveEdits: any SaveChecklistEditsInputBoundary,
        calculateLuggageOccupation: CalculateLuggageOccupationUseCase = CalculateLuggageOccupationUseCase(),
        evaluateLuggageCapacity: EvaluateLuggageCapacityUseCase = EvaluateLuggageCapacityUseCase()
    ) {
        self.tripID = tripID
        self.getTrips = getTrips
        self.updateTrip = updateTrip
        self.getLuggage = getLuggage
        self.getTripItems = getTripItems
        self.createTripItem = createTripItem
        self.deleteTripItem = deleteTripItem
        self.updateQuantity = updateQuantity
        self.updateChecked = updateChecked
        self.saveEdits = saveEdits
        self.calculateLuggageOccupation = calculateLuggageOccupation
        self.evaluateLuggageCapacity = evaluateLuggageCapacity
    }

    // MARK: Loading

    /// Loads the trip if needed, refreshes its bags and fetches the unified checklist.
    ///
    /// Sets ``state`` to `.notFound` if the trip does not exist.
    func load() async {
        guard !isEditing else { return }
        if trip == nil {
            do {
                let trips = try await getTrips.getTrip()
                guard let found = trips.first(where: { $0.id == tripID }) else {
                    state = .notFound
                    return
                }
                trip = found
                selectedLuggageID = found.luggageIDs.first
                errorMessage = nil
            } catch {
                errorMessage = "Não foi possível carregar a viagem."
                state = .notFound
                return
            }
        }
        await loadLuggage()
        await loadItems()
        state = .ready
    }

    /// Updates both detail tabs from the saved plan, including any reconciled items.
    func applySavedPlan(_ saved: Trip, luggage: [Luggage]) async {
        guard saved.id == tripID else { return }
        session = nil
        trip = saved
        self.luggage = luggage
        errorMessage = nil
        if selectedLuggageID.map({ saved.luggageIDs.contains($0) }) != true {
            selectedLuggageID = saved.luggageIDs.first
        }
        await loadItems()
    }

    /// Reloads the registered luggage and drops from the trip the luggage that no longer exists.
    func loadLuggage() async {
        let fetched: [Luggage]
        do {
            fetched = try await getLuggage.getAllLuggages() ?? []
        } catch {
            errorMessage = "Não foi possível carregar as bagagens."
            return
        }
        luggage = fetched
        guard var current = trip else { return }
        let validIDs = Set(luggage.map(\.id))
        current.luggageIDs.removeAll { !validIDs.contains($0) }
        trip = current
        if selectedLuggageID == nil || !validIDs.contains(selectedLuggageID!) {
            selectedLuggageID = current.luggageIDs.first
        }
    }

    /// Loads the unified checklist for the current trip.
    private func loadItems() async {
        guard let trip else { return }

        do {
            let fetchedItems = try await getTripItems.getChecklist(
                luggages: trip.luggageIDs,
                tripID: trip.id
            )

            activeItems = sorted(fetchedItems)
        } catch {
            errorMessage = "Não foi possível carregar os itens do checklist."
        }
    }

    private func sorted(_ items: [Items]) -> [Items] {
        items.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    // MARK: Derived values

    /// The luggage that belongs to this trip, in the trip's order.
    var bags: [Luggage] {
        (trip?.luggageIDs ?? []).compactMap { id in luggage.first { $0.id == id } }
    }
    /// Registered luggage that is not in this trip yet (feeds the "add" picker).
    var bagsAvailableToAdd: [Luggage] {
        luggage.filter { !(trip?.luggageIDs.contains($0.id) ?? false) }
    }
    /// The selected luggage, if it belongs to the trip.
    var selectedBag: Luggage? { bags.first { $0.id == selectedLuggageID } }
    /// Whether the selected luggage can be removed (a trip keeps at least one).
    var canRemoveBag: Bool { bags.count > 1 && selectedBag != nil }

    /// Items of the selected luggage.
    var items: [Items] {
        guard let selectedLuggageID else { return activeItems }
        return activeItems.filter { $0.luggageID == selectedLuggageID }
    }
    /// Items of the selected luggage filtered by whether they are essential.
    func items(essential: Bool) -> [Items] { items.filter { $0.isEssencial == essential } }

    /// Whether the selected luggage currently has at least one essential item.
    var hasEssentialItems: Bool { !items(essential: true).isEmpty }

    /// Occupation breakdown of the currently selected luggage weighted by each checked item's quantity.
    var luggageOccupation: LuggageOccupation {
        calculateLuggageOccupation.execute(
            items: items,
            capacityLiters: selectedBag?.liters.capacityLiters ?? 0
        )
    }

    /// The clamped fraction (`0...1`) representing how much of the selected luggage is occupied.
    var progress: Double {
        luggageOccupation.clampedProgress
    }

    /// Raw occupation ratio of the selected luggage used to evaluate full-capacity warnings.
    var rawOccupationRatio: Double {
        luggageOccupation.rawRatio
    }

    /// Formatted summary label showing the current occupation percentage of the selected luggage.
    var occupationSummaryText: String {
        "Ocupação da mala • \(luggageOccupation.percentage)%"
    }

    /// Warning displayed when the selected luggage reaches or exceeds its maximum capacity, or `nil`.
    var fullLuggageWarning: LuggageFullWarning? {
        evaluateLuggageCapacity.execute(occupationRatio: rawOccupationRatio)
    }

    /// Whether the selected luggage has reached or exceeded its maximum capacity.
    var isLuggageFull: Bool {
        fullLuggageWarning != nil
    }

    /// Whether the given item was manually added by the user and cannot be calculated in
    /// the luggage occupation.
    ///
    /// - Parameter item: Luggage item to inspect.
    /// - Returns: `true` if the item's occupation cannot be calculated.
    func isCustomNonCalculable(_ item: Items) -> Bool {
        calculateLuggageOccupation.unitLiters(for: item) == nil
    }

    /// Whether the currently selected luggage contains at least one non-calculable custom item.
    var hasCustomItemsInSelectedBag: Bool {
        items.contains(where: isCustomNonCalculable)
    }

    /// Shown once under the progress bar when the selected bag has items without a known volume.
    var customItemCaption: String? {
        hasCustomItemsInSelectedBag ? "A estimativa de ocupação considera apenas itens com volume conhecido." : nil
    }

    /// Whether the trip has been completed.
    var isReturnCompleted: Bool { trip?.isReturnCompleted ?? false }
    /// Whether every active item is checked.
    var allChecked: Bool { !activeItems.isEmpty && activeItems.allSatisfy(\.isChecked) }
    
    /// Whether the checklist was completed automatically or manually.
    var isChecklistCompleted: Bool {
        allChecked || (trip?.isChecklistManuallyCompleted ?? false)
    }

    /// A manually completed checklist can be reopened even if no item was checked.
    var canResetChecklist: Bool {
        !isReturnCompleted && (trip?.isChecklistManuallyCompleted == true || activeItems.contains(where: \.isChecked))
    }

    private(set) var isSavingChecklist = false
    private var pendingCheckmarks = 0

    /// A draft must include the result of any checkmarks still being saved.
    var canBeginEditing: Bool {
        trip != nil && !isEditing && !isSavingChecklist && pendingCheckmarks == 0
    }

    // MARK: Item actions

    /// Checks or unchecks an item. The local list changes only after the write succeeds.
    func toggle(_ item: Items) async {
        guard !isSavingChecklist, !isEditing else { return }
        pendingCheckmarks += 1
        defer { pendingCheckmarks -= 1 }
        let target = !item.isChecked
        do {
            try await updateChecked.execute(id: item.id, isChecked: target)
            applyChecked(id: item.id, isChecked: target)
            trip?.isChecklistManuallyCompleted = false
            errorMessage = nil
        } catch {
            errorMessage = "Não foi possível atualizar o item."
        }
    }

    /// Stages the current field before a synchronous selection change or confirmation.
    @discardableResult
    func stageItem(name: String, essential: Bool, quantity: Int) -> Bool {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard isEditing, !isSavingChecklist, !cleanName.isEmpty else { return false }
        guard let bag = selectedLuggageID ?? trip?.luggageIDs.first else {
            errorMessage = "Selecione uma bagagem para adicionar itens."
            return false
        }
        activeItems = sorted(activeItems + [Items(
            name: cleanName, quantity: max(1, quantity), isEssencial: essential,
            isCustom: true, luggageID: bag, tripID: tripID
        )])
        errorMessage = nil
        return true
    }

    /// Adds a custom item to the selected bag, falling back to the trip's first bag.
    ///
    /// Blank names are ignored and quantities below `1` are clamped to `1`. Reports a user-facing
    /// error in ``errorMessage`` when no luggage is available or when persistence fails so failures
    /// never happen silently.
    ///
    /// - Parameters:
    ///   - name: Raw item name typed by the user.
    ///   - essential: Whether the item belongs to the essentials section.
    ///   - quantity: Desired item quantity (minimum `1`).
    /// - Returns: `true` if the item was persisted successfully.
    @discardableResult
    func addItem(name: String, essential: Bool, quantity: Int = 1) async -> Bool {
        if isEditing { return stageItem(name: name, essential: essential, quantity: quantity) }
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { return false }

        guard let luggageID = selectedLuggageID ?? trip?.luggageIDs.first else {
            errorMessage = "Selecione uma bagagem para adicionar itens."
            return false
        }

        let safeQuantity = max(1, quantity)
        errorMessage = nil

        do {
            _ = try await createTripItem.execute(
                CreateItemRequest(
                    name: cleanName,
                    quantity: safeQuantity,
                    isEssencial: essential,
                    isCustom: true,
                    luggageID: luggageID,
                    tripID: tripID
                )
            )
            trip?.isChecklistManuallyCompleted = false
            await loadItems()
            return errorMessage == nil
        } catch {
            errorMessage = "Não foi possível adicionar o item."
            return false
        }
    }

    /// Removes the item with the given identifier.
    func remove(_ id: UUID) async {
        guard let item = activeItems.first(where: { $0.id == id }),
              let luggageID = item.luggageID else { return }

        if isEditing {
            activeItems.removeAll { $0.id == id }
            return
        }
        do {
            try await deleteTripItem.deleteTripItem(itemIds: [id], luggage: luggageID, tripID: tripID)
            activeItems.removeAll { $0.id == id }
            errorMessage = nil
        } catch {
            errorMessage = "Não foi possível remover o item."
        }
    }

    /// Sets an item's quantity (minimum 1).
    func setQuantity(_ id: UUID, _ quantity: Int) async {
        let value = max(1, quantity)
        if isEditing {
            applyQuantity(id: id, value: value)
            return
        }
        do {
            try await updateQuantity.execute(id: id, quantity: value)
            applyQuantity(id: id, value: value)
            errorMessage = nil
        } catch {
            errorMessage = "Não foi possível atualizar a quantidade."
        }
    }

    private func applyChecked(id: UUID, isChecked: Bool) {
        guard let index = activeItems.firstIndex(
            where: { $0.id == id }
        ) else { return }

        activeItems[index].isChecked = isChecked
    }

    private func applyQuantity(id: UUID, value: Int) {
        guard let index = activeItems.firstIndex(
            where: { $0.id == id }
        ) else { return }

        activeItems[index].quantity = value
        activeItems[index].isQuantityEdited = true
    }

    // MARK: Trip luggage actions

    /// Adds registered luggage to the trip. Unknown or duplicate identifiers are ignored.
    func addBags(_ ids: [UUID]) async {
        guard var current = trip, !isSavingChecklist else { return }
        let added = ids.filter { candidate in
            !current.luggageIDs.contains(candidate) && luggage.contains { $0.id == candidate }
        }
        guard !added.isEmpty else { return }
        if isEditing {
            if await stageBags(current.luggageIDs + added, available: luggage) {
                selectedLuggageID = added.first
            }
            return
        }
        current.luggageIDs.append(contentsOf: added)
        if selectedLuggageID == nil { selectedLuggageID = added.first }
        guard await persist(current) else { return }
        await loadItems()
    }

    /// Shares the bag selection across tabs. Temporarily detached rows stay in the draft
    /// so removing and reselecting a bag never discards its unsaved changes.
    @discardableResult
    func stageBags(_ ids: [UUID], available: [Luggage]) async -> Bool {
        guard var draft = session, let current = trip, !isSavingChecklist else { return false }
        isSavingChecklist = true
        defer { isSavingChecklist = false }
        do {
            let added = ids.filter { !current.luggageIDs.contains($0) }
            let fresh = added.filter { draft.detached[$0] == nil }
            if !fresh.isEmpty {
                let rows = try await getTripItems.getChecklist(luggages: fresh, tripID: tripID)
                draft.additionalItems.append(contentsOf: rows)
                activeItems.append(contentsOf: rows)
            }
            for id in current.luggageIDs where !ids.contains(id) {
                draft.detached[id] = activeItems.filter { $0.luggageID == id }
                activeItems.removeAll { $0.luggageID == id }
            }
            for id in added {
                activeItems.append(contentsOf: draft.detached.removeValue(forKey: id) ?? [])
            }
            activeItems = sorted(activeItems)
            session = draft
            luggage = available
            trip?.luggageIDs = ids
            if selectedLuggageID.map({ ids.contains($0) }) != true {
                selectedLuggageID = ids.first
            }
            errorMessage = nil
            return true
        } catch {
            errorMessage = "Não foi possível carregar os itens da bagagem."
            return false
        }
    }

    /// Removes the selected luggage from the trip.
    ///
    /// Its items stop being shown because the checklist only reads the luggages that belong to the
    /// trip — the rows stay in their own table, untouched.
    func removeSelectedBag() async {
        guard canRemoveBag, let id = selectedLuggageID, var current = trip else { return }
        current.luggageIDs.removeAll { $0 == id }
        if isEditing {
            await stageBags(current.luggageIDs, available: luggage)
            return
        }
        selectedLuggageID = current.luggageIDs.first
        guard await persist(current) else { return }
        await loadItems()
    }

    // MARK: - Checklist completion and editing

    /// Captures the persisted values before the first edit, including the selected bag.
    func beginEditing() {
        guard canBeginEditing, let trip else { return }
        session = EditSession(trip: trip, selectedBag: selectedLuggageID, initialItems: activeItems)
        errorMessage = nil
    }

    /// Discards the in-memory draft without performing any writes.
    func cancelEditing() {
        guard let draft = session, !isSavingChecklist else { return }
        trip = draft.trip
        selectedLuggageID = draft.selectedBag
        activeItems = draft.initialItems
        session = nil
        errorMessage = nil
    }

    /// The same manual edits can be saved independently or in a trip update.
    var pendingEdits: ChecklistEdits? {
        guard let draft = session, let current = trip else { return nil }
        return ChecklistEdits(
            tripID: tripID, luggageIDs: current.luggageIDs,
            original: draft.initialItems + draft.additionalItems, edited: activeItems
        )
    }

    /// A failed save leaves the draft open for retry or cancellation.
    @discardableResult
    func saveAndFinishEditing() async -> Bool {
        guard let draft = session, let edits = pendingEdits, !isSavingChecklist else { return false }
        isSavingChecklist = true
        defer { isSavingChecklist = false }
        if edits.luggageIDs == draft.trip.luggageIDs, !edits.hasItemChanges {
            session = nil
            activeItems = draft.initialItems
            errorMessage = nil
            return true
        }
        do {
            try await saveEdits.execute(edits)
            if !edits.additions.isEmpty { trip?.isChecklistManuallyCompleted = false }
            session = nil
            errorMessage = nil
            await loadItems()
            return true
        } catch {
            errorMessage = "Não foi possível salvar as alterações. Tente novamente."
            return false
        }
    }

    /// Clears all bags together. Keep edits and current selection intact on success or failure.
    func resetChecklist() async {
        guard canResetChecklist, !isSavingChecklist, !isEditing else { return }
        isSavingChecklist = true
        defer { isSavingChecklist = false }

        do {
            try await updateChecked.resetChecklist(tripID: tripID)
            var cleared = activeItems
            for index in cleared.indices { cleared[index].isChecked = false }
            activeItems = cleared
            trip?.isChecklistManuallyCompleted = false
            errorMessage = nil
        } catch {
            errorMessage = "Não foi possível reiniciar a lista. Tente novamente."
        }
    }

    /// Saves manual completion without changing item checkmarks or completing the trip.
    /// Adding an unchecked item or changing any checkmark clears manual completion.
    @discardableResult
    func completeChecklist() async -> Bool {
        guard var current = trip, !isSavingChecklist, !isEditing else { return false }
        isSavingChecklist = true
        defer { isSavingChecklist = false }

        current.isChecklistManuallyCompleted = true

        return await persist(current)
    }

    // MARK: Persistence

    /// Updates the local state first (so the UI responds immediately) and then saves through
    /// the use case. If saving fails, the previous trip is restored.
    @discardableResult
    private func persist(_ updated: Trip) async -> Bool {
        let previous = trip
        trip = updated
        do {
            try await updateTrip.updateTrip(updated)
            errorMessage = nil
            return true
        } catch {
            trip = previous
            errorMessage = "Não foi possível salvar as alterações do checklist."
            return false
        }
    }
}
