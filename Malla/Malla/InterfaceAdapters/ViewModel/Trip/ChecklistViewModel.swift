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

@MainActor
@Observable
final class ChecklistViewModel {

    private(set) var trip: Trip?
    private(set) var state: ScreenLoadState = .loading
    private(set) var errorMessage: String?
    private(set) var luggage: [Luggage] = []
    /// Bagagem (aba) selecionada no seletor de chips.
    var selectedLuggageID: UUID?

    private let tripID: UUID
    private let getTrips: any GetTripInputBoudary
    private let updateTrip: any UpdateTripInputBoundary
    private let getLuggage: any GetLuggageInputBoundary

    init(
        tripID: UUID,
        getTrips: any GetTripInputBoudary,
        updateTrip: any UpdateTripInputBoundary,
        getLuggage: any GetLuggageInputBoundary
    ) {
        self.tripID = tripID
        self.getTrips = getTrips
        self.updateTrip = updateTrip
        self.getLuggage = getLuggage
    }

    // MARK: Carregamento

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

    func loadLuggage() async {
        luggage = (try? await getLuggage.getAllLuggages()) ?? []
        guard var current = trip else { return }
        let validIDs = Set(luggage.map(\.id))
        current.luggageIDs.removeAll { !validIDs.contains($0) }
        trip = current
        if selectedLuggageID == nil || !validIDs.contains(selectedLuggageID!) {
            selectedLuggageID = current.luggageIDs.first
        }
    }

    // MARK: Derivados

    var bags: [Luggage] {
        (trip?.luggageIDs ?? []).compactMap { id in luggage.first { $0.id == id } }
    }
    /// Bagagens cadastradas que ainda não estão nesta viagem (alimenta o seletor "adicionar").
    var bagsAvailableToAdd: [Luggage] {
        luggage.filter { !(trip?.luggageIDs.contains($0.id) ?? false) }
    }
    var selectedBag: Luggage? { bags.first { $0.id == selectedLuggageID } }
    var canRemoveBag: Bool { bags.count > 1 && selectedBag != nil }

    var activeItems: [ChecklistItem] { trip?.activeItems ?? [] }

    /// Itens da bagagem selecionada.
    var items: [ChecklistItem] {
        guard let selectedLuggageID else { return activeItems }
        return activeItems.filter { $0.luggageID == selectedLuggageID }
    }
    func items(essential: Bool) -> [ChecklistItem] { items.filter { $0.isEssential == essential } }

    var progress: Double {
        guard !activeItems.isEmpty else { return 0 }
        return Double(activeItems.filter(\.isChecked).count) / Double(activeItems.count)
    }
    var isReturnLeg: Bool { trip?.returnItems != nil }
    var isReturnCompleted: Bool { trip?.isReturnCompleted ?? false }
    var allChecked: Bool { !activeItems.isEmpty && activeItems.allSatisfy(\.isChecked) }

    // MARK: Ações sobre itens

    func toggle(_ item: ChecklistItem) async {
        guard var current = trip,
              let index = current.activeItems.firstIndex(where: { $0.id == item.id }) else { return }
        current.activeItems[index].isChecked.toggle()
        await persist(current)
    }

    func addItem(name: String, essential: Bool) async {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty, var current = trip else { return }
        current.activeItems.append(ChecklistItem(name: cleanName, isEssential: essential, luggageID: selectedLuggageID))
        await persist(current)
    }

    func remove(_ id: UUID) async {
        guard var current = trip else { return }
        current.activeItems.removeAll { $0.id == id }
        await persist(current)
    }

    func setQuantity(_ id: UUID, _ quantity: Int) async {
        guard var current = trip,
              let index = current.activeItems.firstIndex(where: { $0.id == id }) else { return }
        current.activeItems[index].quantity = max(1, quantity)
        await persist(current)
    }

    // MARK: Ações sobre bagagens da viagem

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

    func removeSelectedBag() async {
        guard canRemoveBag, let id = selectedLuggageID, var current = trip else { return }
        current.luggageIDs.removeAll { $0 == id }
        current.activeItems.removeAll { $0.luggageID == id }
        selectedLuggageID = current.luggageIDs.first
        await persist(current)
    }

    // MARK: Ciclo ida → volta

    /// Fecha a lista de ida (cria a de volta, tudo desmarcado).
    func closeOutbound() async {
        guard var current = trip else { return }
        current.closeOutboundList()
        await persist(current)
    }

    /// Conclui a viagem (passa para a aba "Concluídas").
    func finishReturn() async {
        guard var current = trip else { return }
        current.isReturnCompleted = true
        await persist(current)
    }

    func saveAndFinishEditing() async {
        guard let current = trip else { return }
        await persist(current)
    }

    // MARK: Persistência

    /// Atualiza o estado local primeiro (a UI responde na hora) e depois grava via Use Case.
    private func persist(_ updated: Trip) async {
        trip = updated
        do {
            try await updateTrip.updateTrip(updated)
            errorMessage = nil
        } catch {
            errorMessage = "Não foi possível salvar as alterações do checklist."
        }
    }
}
