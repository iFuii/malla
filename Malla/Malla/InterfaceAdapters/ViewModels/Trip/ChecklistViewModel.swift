//
//  ChecklistViewModel.swift
//  Malla
//
//  [NOVO] ViewModel da tela "Checklist da viagem".
//  Toda alteração (marcar, adicionar, remover, quantidade, bagagens, fechar lista de ida,
//  concluir volta) passa pelo `UpdateTripInputBoundary` — a View nunca toca no repositório.
//  Navegação (voltar, ir para "Mala pronta") continua no `Coordinator`, chamado pela View, para
//  o ViewModel não conhecer rotas.
//

import Foundation
import Observation

/// View model for the trip checklist screen.
///
/// Every change (check, add, remove, quantity, luggage, closing the outbound list, finishing
/// the return) goes through ``UpdateTripInputBoundary``; the view never touches a repository.
/// Navigation stays in the ``Coordinator``, called by the view, so this type knows no routes.
///
/// ## Save results
///
/// The actions that end a flow (``saveAndFinishEditing()``, ``closeOutbound()`` and
/// ``finishReturn()``) return whether the trip was saved, so the view navigates only after a
/// successful save. When a save fails, the in-memory trip is restored to its last saved value
/// and ``errorMessage`` is set.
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

    private let tripID: UUID
    private let getTrips: any GetTripInputBoudary
    private let updateTrip: any UpdateTripInputBoundary
    private let getLuggage: any GetLuggageInputBoundary
    private let calculateLuggageOccupation: CalculateLuggageOccupationUseCase
    private let evaluateLuggageCapacity: EvaluateLuggageCapacityUseCase

    init(
        tripID: UUID,
        getTrips: any GetTripInputBoudary,
        updateTrip: any UpdateTripInputBoundary,
        getLuggage: any GetLuggageInputBoundary,
        calculateLuggageOccupation: CalculateLuggageOccupationUseCase = CalculateLuggageOccupationUseCase(),
        evaluateLuggageCapacity: EvaluateLuggageCapacityUseCase = EvaluateLuggageCapacityUseCase()
    ) {
        self.tripID = tripID
        self.getTrips = getTrips
        self.updateTrip = updateTrip
        self.getLuggage = getLuggage
        self.calculateLuggageOccupation = calculateLuggageOccupation
        self.evaluateLuggageCapacity = evaluateLuggageCapacity
    }

    // MARK: Loading

    /// Loads the trip and the luggage list, then marks the screen as ready.
    ///
    /// Sets ``state`` to `.notFound` if the trip does not exist.
    func load() async {
        if trip == nil {
            let trips = (try? await getTrips.getTrip()) ?? []
            guard let found = trips.first(where: { $0.id == tripID }) else {
                state = .notFound
                return
            }
            trip = found
            selectedLuggageID = found.luggageIDs.first
        }
        await loadLuggage()
        state = .ready
    }

    /// Reloads the registered luggage and drops from the trip the luggage that no longer exists.
    ///
    /// If reading fails, the current luggage list and the trip are left untouched and
    /// ``errorMessage`` is set. Filtering with an empty list would remove every luggage from the
    /// trip in memory, and the next save would persist that loss.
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

    /// The items of the active list (outbound, or return once the outbound list is closed).
    var activeItems: [ChecklistItem] { trip?.activeItems ?? [] }

    /// Items of the selected luggage.
    var items: [ChecklistItem] {
        guard let selectedLuggageID else { return activeItems }
        return activeItems.filter { $0.luggageID == selectedLuggageID }
    }
    /// Items of the selected luggage filtered by whether they are essential.
    func items(essential: Bool) -> [ChecklistItem] { items.filter { $0.isEssential == essential } }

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
    /// - Parameter item: Checklist item to inspect.
    /// - Returns: `true` if the item's occupation cannot be calculated.
    func isCustomNonCalculable(_ item: ChecklistItem) -> Bool {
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
    /// - Parameter item: Checklist item to inspect.
    /// - Returns: A caption string for non-calculable custom items, or `nil` otherwise.
    func occupationCaption(for item: ChecklistItem) -> String? {
        isCustomNonCalculable(item) ? Self.customItemRowCaption : nil
    }
    /// Whether the active list is the return list.
    var isReturnLeg: Bool { trip?.returnItems != nil }
    /// Whether the trip has been completed.
    var isReturnCompleted: Bool { trip?.isReturnCompleted ?? false }
    /// Whether every active item is checked.
    var allChecked: Bool { !activeItems.isEmpty && activeItems.allSatisfy(\.isChecked) }

    // MARK: Item actions

    /// Toggles the checked state of an item.
    func toggle(_ item: ChecklistItem) async {
        guard var current = trip,
              let index = current.activeItems.firstIndex(where: { $0.id == item.id }) else { return }
        current.activeItems[index].isChecked.toggle()
        await persist(current)
    }

    /// Adds a custom item manually entered by the user to the selected luggage. Blank names are ignored.
    func addItem(name: String, essential: Bool) async {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty, var current = trip else { return }
        current.activeItems.append(
            ChecklistItem(
                name: cleanName,
                isEssential: essential,
                luggageID: selectedLuggageID,
                isCustom: true
            )
        )
        await persist(current)
    }

    /// Removes the item with the given identifier.
    func remove(_ id: UUID) async {
        guard var current = trip else { return }
        current.activeItems.removeAll { $0.id == id }
        await persist(current)
    }

    /// Sets an item's quantity (minimum 1).
    func setQuantity(_ id: UUID, _ quantity: Int) async {
        guard var current = trip,
              let index = current.activeItems.firstIndex(where: { $0.id == id }) else { return }
        current.activeItems[index].quantity = max(1, quantity)
        await persist(current)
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
        await persist(current)
    }

    /// Removes the selected luggage, and its items, from the trip.
    func removeSelectedBag() async {
        guard canRemoveBag, let id = selectedLuggageID, var current = trip else { return }
        current.luggageIDs.removeAll { $0 == id }
        current.activeItems.removeAll { $0.luggageID == id }
        selectedLuggageID = current.luggageIDs.first
        await persist(current)
    }

    // MARK: Outbound → return cycle

    /// Closes the outbound list (creates the return list, all unchecked).
    ///
    /// - Returns: `true` if the trip was saved.
    @discardableResult
    func closeOutbound() async -> Bool {
        guard var current = trip else { return false }
        current.closeOutboundList()
        return await persist(current)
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

    /// Saves the current state of the trip.
    ///
    /// - Returns: `true` if the trip was saved.
    @discardableResult
    func saveAndFinishEditing() async -> Bool {
        guard let current = trip else { return false }
        return await persist(current)
    }

    // MARK: Persistence

    /// Updates the local state first (so the UI responds immediately) and then saves through
    /// the use case. If saving fails, the previous trip is restored.
    ///
    /// - Returns: `true` if the trip was saved.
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
