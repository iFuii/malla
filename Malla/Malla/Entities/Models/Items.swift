//
//  Items.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 30/11/26.
//

import Foundation

/// Pure domain value representing a luggage item in the outbound or return checklist.
nonisolated struct Items: Identifiable, Sendable, Equatable {

    /// Unique identifier of the item.
    var id: UUID
    /// Display name of the item.
    var name: String
    /// Selected item quantity.
    var quantity: Int
    /// Estimated unit volume in liters for catalog items, or `nil` when unknown.
    var size: Double?
    /// Whether the item belongs to the essentials section of the checklist.
    var isEssencial: Bool
    /// Whether the item is currently checked off in the checklist.
    var isChecked: Bool
    /// `false` for the outbound list; `true` for the return list.
    var isReturn: Bool
    /// `true` when manually added by the user (excluded from luggage occupation calculations).
    var isCustom: Bool
    /// Nil for older records whose quantity has no recorded edit history.
    var isQuantityEdited: Bool?
    /// Stable catalog key, independent of the row UUID and localized label.
    var catalogID: String?
    /// Identifier of the luggage that owns this item.
    var luggageID: UUID?
    /// Identifier of the trip that owns this item, or `nil` for standalone luggage items.
    var tripID: UUID?

    init(
        id: UUID = UUID(),
        name: String,
        quantity: Int = 1,
        size: Double? = nil,
        isEssencial: Bool = false,
        isChecked: Bool = false,
        isReturn: Bool = false,
        isCustom: Bool = false,
        isQuantityEdited: Bool? = false,
        catalogID: String? = nil,
        luggageID: UUID? = nil,
        tripID: UUID? = nil
    ) {
        self.id = id
        self.name = name
        self.quantity = quantity
        self.size = size
        self.isEssencial = isEssencial
        self.isChecked = isChecked
        self.isReturn = isReturn
        self.isCustom = isCustom
        self.isQuantityEdited = isQuantityEdited
        self.catalogID = catalogID
        self.luggageID = luggageID
        self.tripID = tripID
    }
}
