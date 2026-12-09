//
//  TripLuggageMapper.swift
//  Malla
//

import Foundation

/// Translates between the pure domain ``TripLuggage`` entity and the SwiftData ``TripLuggageModel``.
nonisolated enum TripLuggageMapper {

    /// Maps a persisted ``TripLuggageModel`` into a pure domain ``TripLuggage`` value.
    ///
    /// - Parameter model: SwiftData trip luggage model read from the store.
    /// - Returns: A domain ``TripLuggage`` entity referencing its trip by identifier and mapped ``Items``.
    /// - Throws: ``TripLuggageUseCaseError/emptyTrip`` when the persisted model has no owning trip.
    static func toEntity(_ model: TripLuggageModel) throws -> TripLuggage {
        guard let tripID = model.trip?.id else {
            throw TripLuggageUseCaseError.emptyTrip
        }
        return TripLuggage(
            id: model.id,
            name: model.name,
            litersTotal: model.litersTotal,
            tripID: tripID,
            items: (model.items ?? []).map(TripItemMapper.toEntity)
        )
    }

    /// Creates a new ``TripLuggageModel`` populated from a domain ``TripLuggage`` and resolved relationships.
    ///
    /// - Parameters:
    ///   - entity: Domain trip luggage to convert.
    ///   - trip: Resolved SwiftData owning trip model.
    ///   - items: Resolved SwiftData item models associated with the luggage.
    /// - Returns: A newly instantiated ``TripLuggageModel``.
    static func toModel(
        _ entity: TripLuggage,
        trip: TripModel,
        items: [TripItemModel]
    ) -> TripLuggageModel {
        TripLuggageModel(
            id: entity.id,
            name: entity.name,
            litersTotal: entity.litersTotal,
            trip: trip,
            itens: items
        )
    }

    /// Copies mutable fields and resolved relationships from a domain ``TripLuggage`` onto an existing model.
    ///
    /// - Parameters:
    ///   - entity: Updated domain trip luggage values.
    ///   - model: Managed SwiftData model to update in place.
    ///   - trip: Resolved SwiftData owning trip model.
    ///   - items: Resolved SwiftData item models associated with the luggage.
    static func apply(
        _ entity: TripLuggage,
        to model: TripLuggageModel,
        trip: TripModel,
        items: [TripItemModel]
    ) {
        model.name = entity.name
        model.litersTotal = entity.litersTotal
        model.trip = trip
        model.items = items
    }
}
