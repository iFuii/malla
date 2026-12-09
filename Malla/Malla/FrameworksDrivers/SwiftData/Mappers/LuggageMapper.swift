//
//  LuggageMapper.swift
//  Malla
//

import Foundation

/// Translates between the pure domain ``Luggage`` entity and the SwiftData ``LuggageModel``.
nonisolated enum LuggageMapper {

    /// Maps a persisted ``LuggageModel`` into a pure domain ``Luggage`` value.
    ///
    /// - Parameter model: SwiftData luggage model read from the store.
    /// - Returns: A domain ``Luggage`` entity, defaulting unknown legacy types to `.rodinhas`.
    static func toEntity(_ model: LuggageModel) -> Luggage {
        Luggage(
            id: model.id,
            name: model.name,
            liters: model.liters,
            occupation: model.occupation,
            type: LuggageType(rawValue: model.typeRawValue ?? "") ?? .rodinhas
        )
    }

    /// Creates a new ``LuggageModel`` populated from a domain ``Luggage`` entity.
    ///
    /// - Parameter entity: Domain luggage to convert.
    /// - Returns: A newly instantiated ``LuggageModel``.
    static func toModel(_ entity: Luggage) -> LuggageModel {
        LuggageModel(
            id: entity.id,
            name: entity.name,
            liters: entity.liters,
            occupation: entity.occupation,
            type: entity.type
        )
    }

    /// Copies mutable fields from a domain ``Luggage`` onto an existing ``LuggageModel``.
    ///
    /// - Parameters:
    ///   - entity: Updated domain luggage values.
    ///   - model: Managed SwiftData model to update in place.
    static func apply(_ entity: Luggage, to model: LuggageModel) {
        model.name = entity.name
        model.liters = entity.liters
        model.occupation = entity.occupation
        model.typeRawValue = entity.type.rawValue
    }
}
