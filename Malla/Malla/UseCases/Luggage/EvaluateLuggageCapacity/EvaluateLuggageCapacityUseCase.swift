//
//  EvaluateLuggageCapacityUseCase.swift
//  Malla
//

import Foundation

/// Presentation-ready warning model emitted when a luggage reaches or exceeds its maximum capacity.
nonisolated struct LuggageFullWarning: Equatable, Sendable {
    /// Short headline displayed in the warning banner.
    let title: String
    /// Supporting explanation guiding the user on how to resolve the capacity limit.
    let message: String
    /// `true` when the occupied volume strictly exceeds `100%` of capacity; `false` at exact `100%`.
    let isOverCapacity: Bool
}

/// Pure domain use case that determines whether a luggage has reached or exceeded maximum capacity.
nonisolated struct EvaluateLuggageCapacityUseCase: Sendable {

    /// Evaluates the raw occupation ratio (`occupied / capacity`) and returns a warning when full.
    ///
    /// - Parameter occupationRatio: Raw occupation ratio where `1.0` represents `100%` capacity.
    /// - Returns: A ``LuggageFullWarning`` when `occupationRatio >= 1.0`, or `nil` when space remains.
    func execute(occupationRatio: Double) -> LuggageFullWarning? {
        guard occupationRatio >= 1.0 else { return nil }
        let isOverCapacity = occupationRatio > 1.0

        return LuggageFullWarning(
            title: isOverCapacity ? "Mala acima da capacidade máxima" : "Mala cheia",
            message: isOverCapacity
                ? "Os itens selecionados ultrapassaram o espaço desta mala. Reduza quantidades ou adicione outra bagagem."
                : "Esta mala atingiu a capacidade máxima estimada.",
            isOverCapacity: isOverCapacity
        )
    }
}
