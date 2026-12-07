//
//  EstimateLuggageUseCase.swift
//  Malla
//
//  [NOVO] Regra de negócio: estima os litros necessários para a viagem e compara com a
//  capacidade das bagagens escolhidas (alerta "mala pequena demais" do formulário).
//

import Foundation

struct LuggageAssessment {
    let neededLiters: Int
    let capacityLiters: Int
    var isInsufficient: Bool { capacityLiters < neededLiters }
}

struct EstimateLuggageUseCase {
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
