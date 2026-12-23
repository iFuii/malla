//
//  TripItemMapper.swift
//  Malla
//

import Foundation

/// Translates between the pure domain ``Items`` entity and the SwiftData ``TripItemModel``.
nonisolated enum TripItemMapper {

    /// Maps a persisted ``TripItemModel`` into a pure domain ``Items`` value.
    ///
    /// - Parameter model: SwiftData item model read from the store.
    /// - Returns: A domain ``Items`` entity.
    static func toEntity(_ model: TripItemModel) -> Items {
        Items(
            id: model.id,
            name: model.name,
            quantity: model.quantity,
            size: model.size,
            isEssencial: model.isEssencial,
            isChecked: model.isChecked,
            isReturn: model.isReturn,
            isCustom: model.isCustom,
            isQuantityEdited: model.isQuantityEdited,
            catalogID: model.catalogID,
            luggageID: model.luggage?.id,
            tripID: model.tripID ?? model.trip?.id
        )
    }

    /// Creates a new ``TripItemModel`` populated from a domain ``Items`` entity.
    ///
    /// - Parameter entity: Domain item to convert.
    /// - Returns: A newly instantiated ``TripItemModel`` without attached relationships.
    static func toModel(_ entity: Items) -> TripItemModel {
        TripItemModel(
            id: entity.id,
            name: entity.name,
            quantity: entity.quantity,
            size: entity.size,
            isEssencial: entity.isEssencial,
            isChecked: entity.isChecked,
            isReturn: entity.isReturn,
            isCustom: entity.isCustom,
            isQuantityEdited: entity.isQuantityEdited,
            catalogID: entity.catalogID,
            tripID: entity.tripID
        )
    }
}
