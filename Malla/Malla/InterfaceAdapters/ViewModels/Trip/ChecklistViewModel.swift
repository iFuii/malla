//
//  ChecklistViewModel.swift
//  Malla
//
//  ViewModel da tela "Checklist da viagem".
//
//  Itens são linhas de `TripItemModel`: cada ação (marcar, adicionar, remover, quantidade) passa
//  por um use case de item, não pelo save da viagem.
//

import Foundation
import Observation

/// View model for the trip checklist screen.
///
/// [CHANGED] The checklist no longer comes from `Trip`. The items are read from
/// ``GetTripItemInputBoundary`` and written through the item boundaries, so checking a box updates one
/// row instead of rewriting the whole trip.
///
/// [CHANGED] `isReturnLeg` is derived from the data: the trip is on the return leg once it has
/// return items. Nothing is stored on the trip for it, and closing the outbound list only copies
/// the items — no trip save is involved.
///
/// Navigation stays in the ``Coordinator``, called by the view, so this type knows no routes.
@MainActor
@Observable
final class ChecklistViewModel {

    /// The trip being edited, or `nil` until it is loaded.
    private(set) var trip: Trip?
    /// The loading state of the screen.
    private(set) var state: ScreenLoadState = .loading
    /// A user-facing message for the last failure, or `nil` when there is none.
    private(set) var errorMessage: String?
    /// Whether the outbound finish-packing confirmation alert is visible.
    var isShowingFinishPackingAlert = false
    /// All registered luggage.
    private(set) var luggage: [Luggage] = []
    /// The luggage (tab) selected in the chip selector.
    var selectedLuggageID: UUID?

    /// Items of the outbound checklist.
    private(set) var outboundItems: [Items] = []
    /// Items of the return checklist. Non-empty means the outbound list is closed.
    private(set) var returnItems: [Items] = []

    private let tripID: UUID
    private let getTrips: any GetTripInputBoundary
    private let updateTrip: any UpdateTripInputBoundary
    private let getLuggage: any GetLuggageInputBoundary
    private let getTripItems: any GetTripItemInputBoundary
    private let createTripItem: any CreateItemInputBoundary
    private let deleteTripItem: any DeleteTripItemInputBoundary
    private let updateQuantity: any UpdateTripItemQuantityInputBoundary
    private let updateChecked: any UpdateTripItemCheckedInputBoundary
    private let closeOutboundItems: any CloseOutboundItemsInputBoundary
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
        closeOutboundItems: any CloseOutboundItemsInputBoundary,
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
        self.closeOutboundItems = closeOutboundItems
        self.calculateLuggageOccupation = calculateLuggageOccupation
        self.evaluateLuggageCapacity = evaluateLuggageCapacity
    }

    // MARK: Loading

    /// Loads the trip, the luggage list and both checklist legs, then marks the screen as ready.
    ///
    /// Sets ``state`` to `.notFound` if the trip does not exist.
    func load() async {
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

    /// Reads both legs for the current trip. The return query tells whether the outbound list was already closed.
    private func loadItems() async {
        guard let trip else { return }
        do {
            let outbound = try await getTripItems.get(
                luggages: trip.luggageIDs,
                tripID: trip.id,
                isReturn: false
            )
            let returning = try await getTripItems.get(
                luggages: trip.luggageIDs,
                tripID: trip.id,
                isReturn: true
            )
            outboundItems = sorted(outbound)
            returnItems = sorted(returning)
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

    /// Whether the outbound list is already closed.
    ///
    /// [NEW] Derived from the items instead of a flag on the trip.
    var isReturnLeg: Bool { !returnItems.isEmpty }

    /// The leg shown in the header.
    var leg: WayTypeModel { isReturnLeg ? .returnWay : .goWay }

    /// The items of the active list (outbound, or return once the outbound list is closed).
    var activeItems: [Items] { isReturnLeg ? returnItems : outboundItems }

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

    /// Caption explaining that manually added items cannot be included in luggage occupation.
    static let customItemOccupationCaption =
        "Itens personalizados não podem ser calculados na ocupação da mala."

    /// Short per-row caption shown beneath custom user-added items.
    static let customItemRowCaption = "Não calculado na ocupação da mala"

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

    /// Informational caption shown in the summary card when the selected luggage contains custom
    /// items, or `nil` when all items in the bag are calculable.
    var customItemCaption: String? {
        hasCustomItemsInSelectedBag ? Self.customItemOccupationCaption : nil
    }

    /// Helper caption displayed while the user is typing a new manually added item.
    var addCustomItemHelperCaption: String {
        Self.customItemOccupationCaption
    }

    /// Per-item informational caption explaining why the item is excluded from occupation,
    /// or `nil` for calculable catalog items.
    ///
    /// - Parameter item: Luggage item to inspect.
    /// - Returns: A caption string for non-calculable custom items, or `nil` otherwise.
    func occupationCaption(for item: Items) -> String? {
        isCustomNonCalculable(item) ? Self.customItemRowCaption : nil
    }
    /// Whether the trip has been completed.
    var isReturnCompleted: Bool { trip?.isReturnCompleted ?? false }
    /// Whether every active item is checked.
    var allChecked: Bool { !activeItems.isEmpty && activeItems.allSatisfy(\.isChecked) }
    
    /// Whether the checklist was completed automatically or manually.
    var isChecklistCompleted: Bool {
        allChecked || (trip?.isChecklistManuallyCompleted ?? false)
    }

    // MARK: Item actions

    /// Checks or unchecks an item. The local list changes only after the write succeeds.
    func toggle(_ item: Items) async {
        let target = !item.isChecked
        do {
            try await updateChecked.execute(id: item.id, isChecked: target)
            applyChecked(id: item.id, isChecked: target)
            if !target {
                trip?.isChecklistManuallyCompleted = false
            }
            errorMessage = nil
        } catch {
            errorMessage = "Não foi possível atualizar o item."
        }
    }

    /// Adds a custom item manually entered by the user to the selected luggage and active leg.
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
                    isReturn: isReturnLeg,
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

        do {
            try await deleteTripItem.deleteTripItem(itemIds: [id], luggage: luggageID, tripID: tripID)
            outboundItems.removeAll { $0.id == id }
            returnItems.removeAll { $0.id == id }
            errorMessage = nil
        } catch {
            errorMessage = "Não foi possível remover o item."
        }
    }

    /// Sets an item's quantity (minimum 1).
    func setQuantity(_ id: UUID, _ quantity: Int) async {
        let value = max(1, quantity)
        do {
            try await updateQuantity.execute(id: id, quantity: value)
            applyQuantity(id: id, value: value)
            errorMessage = nil
        } catch {
            errorMessage = "Não foi possível atualizar a quantidade."
        }
    }

    private func applyChecked(id: UUID, isChecked: Bool) {
        if let index = outboundItems.firstIndex(where: { $0.id == id }) {
            outboundItems[index].isChecked = isChecked
        }
        if let index = returnItems.firstIndex(where: { $0.id == id }) {
            returnItems[index].isChecked = isChecked
        }
    }

    private func applyQuantity(id: UUID, value: Int) {
        if let index = outboundItems.firstIndex(where: { $0.id == id }) {
            outboundItems[index].quantity = value
        }
        if let index = returnItems.firstIndex(where: { $0.id == id }) {
            returnItems[index].quantity = value
        }
    }

    // MARK: Trip luggage actions

    /// Adds registered luggage to the trip. Unknown or duplicate identifiers are ignored.
    func addBags(_ ids: [UUID]) async {
        guard var current = trip else { return }
        let added = ids.filter { candidate in
            !current.luggageIDs.contains(candidate) && luggage.contains { $0.id == candidate }
        }
        guard !added.isEmpty else { return }
        current.luggageIDs.append(contentsOf: added)
        if selectedLuggageID == nil { selectedLuggageID = added.first }
        guard await persist(current) else { return }
        await loadItems()
    }

    /// Removes the selected luggage from the trip.
    ///
    /// Its items stop being shown because the checklist only reads the luggages that belong to the
    /// trip — the rows stay in their own table, untouched.
    func removeSelectedBag() async {
        guard canRemoveBag, let id = selectedLuggageID, var current = trip else { return }
        current.luggageIDs.removeAll { $0 == id }
        selectedLuggageID = current.luggageIDs.first
        guard await persist(current) else { return }
        await loadItems()
    }

    // MARK: Outbound → return cycle

    /// Opens the confirmation alert before closing the outbound checklist.
    func requestFinishPacking() {
        isShowingFinishPackingAlert = true
    }

    /// Dismisses the confirmation alert and keeps the user on the outbound checklist.
    func cancelFinishPacking() {
        isShowingFinishPackingAlert = false
    }

    /// Closes the outbound list by copying its items into the return list, all unchecked.
    ///
    /// [CHANGED] Only the items are written. There is no trip save: the leg is derived from the
    /// return items that the copy creates, so a failure cannot leave the trip marked as being on
    /// the return leg without a return list.
    ///
    /// - Returns: `true` if the return list is in place.
    @discardableResult
    func closeOutbound() async -> Bool {
        guard let trip else { return false }
        do {
            try await closeOutboundItems.execute(luggages: trip.luggageIDs, tripID: trip.id)
            await loadItems()
            errorMessage = nil
            return isReturnLeg
        } catch {
            errorMessage = "Não foi possível fechar a lista de ida."
            return false
        }
    }

    /// Completes the trip (it moves to the "Completed" tab).
    ///
    /// - Returns: `true` if the trip was saved.
    @discardableResult
    func finishReturn() async -> Bool {
        guard var current = trip else { return false }
        current.isReturnCompleted = true
        return await persist(current)
    }

    /// Saves the current state of the trip (luggage, reminders, completion).
    ///
    /// - Returns: `true` if the trip was saved.
    @discardableResult
    func saveAndFinishEditing() async -> Bool {
        guard let current = trip else { return false }
        return await persist(current)
    }
    
    /// Explicitly completes the checklist without changing individual items.
    @discardableResult
    func completeChecklist() async -> Bool {
        guard var current = trip else { return false }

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
