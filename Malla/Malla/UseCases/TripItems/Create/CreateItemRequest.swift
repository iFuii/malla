//
//  CreateItemRequest.swift
//  Malla
//
//  Created by Julio Sampaio on 27/11/26.
//

import Foundation

/// Input of ``CreateItemUseCase``.
///
/// Carries the target `luggageID` and optional `tripID` so checklist items added for a trip remain
/// strictly isolated even when multiple trips reuse the same registered luggage.
struct CreateItemRequest: Sendable {

    var id: UUID
    var name: String
    var quantity: Int
    var size: Double?
    var isEssencial: Bool
    /// `false` adds the item to the outbound list; `true` to the return list.
    var isReturn: Bool
    /// `true` when manually added by the user (excluded from luggage occupation).
    var isCustom: Bool
    var catalogID: String?
    /// The luggage that owns the new item.
    var luggageID: UUID
    /// Identifier of the trip that owns this item, or `nil` for standalone luggage items.
    var tripID: UUID?

    init(
        id: UUID = UUID(),
        name: String,
        quantity: Int = 1,
        size: Double? = nil,
        isEssencial: Bool = false,
        isReturn: Bool = false,
        isCustom: Bool = false,
        catalogID: String? = nil,
        luggageID: UUID,
        tripID: UUID? = nil
    ) {
        self.id = id
        self.name = name
        self.quantity = quantity
        self.size = size
        self.isEssencial = isEssencial
        self.isReturn = isReturn
        self.isCustom = isCustom
        self.catalogID = catalogID
        self.luggageID = luggageID
        self.tripID = tripID
    }
}
