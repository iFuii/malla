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

        let essential: [(String, Int)] = [
                    ("Documento", 1), ("Passagens", 1),
                    ("Celular", 1), ("Carregador", 1),
                    ("Escova de dentes", 1), ("Pasta de dentes", 1), ("Desodorante", 1),
                    ("Roupas íntimas", days + 1), ("Meias", days),
                    ("Camisetas", days), ("Calça", 2), ("Short", 2), ("Pijama", 1)
                ]
                let extras: [(String, Int)] = trip.type == .work
                    ? [("Notebook", 1), ("Carregador do notebook", 1)]
                    : [("Protetor solar", 1), ("Chinelo", 1)]
 

        return essential.map {
            ChecklistItem(
                name: $0.0,
                quantity: $0.1,
                isEssential: true,
                luggageID: firstBag,
                unitLiters: CalculateLuggageOccupationUseCase.defaultUnitLiters(forItemNamed: $0.0)
            )
        } + extras.map {
            ChecklistItem(
                name: $0.0,
                quantity: $0.1,
                isEssential: false,
                luggageID: lastBag,
                unitLiters: CalculateLuggageOccupationUseCase.defaultUnitLiters(forItemNamed: $0.0)
            )
        }
    }
}

