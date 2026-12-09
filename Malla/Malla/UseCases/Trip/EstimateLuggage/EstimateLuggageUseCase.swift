//
//  EstimateLuggageUseCase.swift
//  Malla
//
//  [NOVO] Regra de negócio: estima os litros necessários para a viagem e compara com a
//  capacidade das bagagens escolhidas (alerta "mala pequena demais" do formulário).
//

import Foundation

/// Result comparing estimated packing volume required for a trip against selected luggage capacity.
nonisolated struct LuggageAssessment: Sendable {
    /// Estimated total liters needed for the trip duration and purpose.
    let neededLiters: Int
    /// Combined liter capacity of the selected luggages.
    let capacityLiters: Int
    /// Whether the selected luggages fall short of ``neededLiters``.
    var isInsufficient: Bool { capacityLiters < neededLiters }
}

/// Pure domain use case estimating required luggage volume for a trip.
nonisolated struct EstimateLuggageUseCase: Sendable {
    /// Computes the ``LuggageAssessment`` for the given trip length, type, and selected bags.
    ///
    /// - Parameters:
    ///   - days: Number of travel days (clamped to at least 1).
    ///   - type: Purpose of the trip.
    ///   - luggage: Selected ``Luggage`` entities.
    /// - Returns: A ``LuggageAssessment`` summarizing required vs. available capacity.
    func execute(days: Int, type: TripType, luggage: [Luggage]) -> LuggageAssessment {
        let extra = type == .work ? 5 : 0
        return LuggageAssessment(
            neededLiters: 10 + max(days, 1) * 11 + extra,
            capacityLiters: luggage.reduce(0) { total, bag in
                total + (Int(bag.liters.rawValue.filter(\.isNumber)) ?? 0)
            }
        )
    }
}
