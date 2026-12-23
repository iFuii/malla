//
//  GenerateChecklistUseCase.swift
//  Malla
//
//  [NOVO] Regra de negócio: monta o checklist inicial de uma viagem (essenciais + extras por
//  motivo), distribuindo os itens entre a primeira e a última bagagem escolhidas.
//  É puro (sem repositório): só transforma `Trip` em `[ChecklistItem]`, logo é testável sem banco.
//

import Foundation

/// Pure domain use case that builds the default checklist for a trip.
///
/// Generates standard essential items—scaling clothing quantities from the trip's duration in
/// days—plus purpose-specific extras (`.work` vs `.freeTime`), distributing essentials to the
/// first selected luggage and extras to the last selected luggage.
nonisolated struct GenerateChecklistUseCase: Sendable {

    /// Generates the default outbound checklist items for the given trip.
    ///
    /// Quantities for daily clothing scale with `max(1, trip.duration)`:
    /// - `"Roupas íntimas"`: `days + 1`
    /// - `"Camisetas"`: `days`
    ///
    /// - Parameter trip: Domain trip whose duration, type, and selected luggages drive generation.
    /// - Returns: Generated default catalog items with estimated unit volumes in liters.
    func execute(for trip: Trip) -> [ChecklistItem] {
        let days = max(1, trip.duration)
        let firstBag = trip.luggageIDs.first
        let lastBag = trip.luggageIDs.last ?? firstBag

        typealias Suggestion = (key: String, name: String, quantity: Int)
        let essential: [Suggestion] = [
            ("document", "Documento", 1), ("tickets", "Passagens", 1),
            ("phone", "Celular", 1), ("charger", "Carregador", 1),
            ("toothbrush", "Escova de dentes", 1), ("toothpaste", "Pasta de dentes", 1),
            ("deodorant", "Desodorante", 1), ("underwear", "Roupas íntimas", days + 1),
            ("socks", "Meias", days), ("shirts", "Camisetas", days),
            ("pants", "Calça", 2), ("shorts", "Short", 2), ("pajamas", "Pijama", 1)
        ]
        let extras: [Suggestion] = trip.type == .work
            ? [("laptop", "Notebook", 1), ("laptopCharger", "Carregador do notebook", 1)]
            : [("sunscreen", "Protetor solar", 1), ("flipFlops", "Chinelo", 1)]

        func makeItem(_ entry: Suggestion, essential: Bool) -> ChecklistItem {
            ChecklistItem(
                catalogID: entry.key,
                name: entry.name,
                quantity: entry.quantity,
                isEssential: essential,
                luggageID: essential ? firstBag : lastBag,
                unitLiters: CalculateLuggageOccupationUseCase.defaultUnitLiters(forItemNamed: entry.name)
            )
        }

        return essential.map { makeItem($0, essential: true) }
            + extras.map { makeItem($0, essential: false) }
    }
}
