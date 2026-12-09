//
//  TripItemModel.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 27/11/26.
//
import SwiftData
import Foundation

/// The SwiftData model of a luggage item, persisted through ``TripItemModel`` and linked to
/// ``TripModel`` and ``TripLuggageModel`` (cascade).
///
/// `isChecked` and `isReturn` bring the checklist state into SwiftData. They are declared
/// with a default value so SwiftData can migrate the existing table without losing the items
/// already saved.
@Model
final class TripItemModel {

    var id: UUID
    var name: String
    var quantity: Int
    var size: Double?
    var isEssencial: Bool

    /// Whether the item is checked in the checklist.
    var isChecked: Bool = false
    /// `false` = outbound list; `true` = return list.
    var isReturn: Bool = false
    /// `true` when manually added by the user (excluded from luggage occupation).
    var isCustom: Bool = false

    var trip: TripModel?
    var luggage: TripLuggageModel?

    init(
        id: UUID,
        name: String,
        quantity: Int = 1,
        size: Double? = nil,
        isEssencial: Bool = false,
        isChecked: Bool = false,
        isReturn: Bool = false,
        isCustom: Bool = false
    ) {
        self.id = id
        self.name = name
        self.quantity = quantity
        self.size = size
        self.isEssencial = isEssencial
        self.isChecked = isChecked
        self.isReturn = isReturn
        self.isCustom = isCustom
    }

    convenience init(copying template: ItemModel) {
        self.init(
            id: template.id,
            name: template.name,
            quantity: template.quantity,
            size: template.size,
            isEssencial: template.isEssencial
        )
    }
}
