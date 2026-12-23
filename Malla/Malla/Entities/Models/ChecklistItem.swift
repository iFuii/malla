//
//  ChecklistItem.swift
//  Malla
//

import Foundation

/// Pure domain template item produced by ``GenerateChecklistUseCase`` and evaluated by
/// ``CalculateLuggageOccupationUseCase``.
nonisolated struct ChecklistItem: Identifiable, Codable, Equatable, Sendable {
    var id: UUID
    /// Identifies the suggestion across generations, even when its label changes.
    var catalogID: String?
    var name: String
    var quantity: Int
    var isEssential: Bool
    var isChecked: Bool
    /// Identifier of the luggage assigned to this item.
    var luggageID: UUID?
    /// Estimated unit volume in liters for catalog items, or `nil` when unknown.
    var unitLiters: Double?
    /// Indicates whether the item was manually added by the user and therefore cannot be
    /// calculated in the luggage occupation.
    var isCustom: Bool

    init(
        id: UUID = UUID(),
        catalogID: String? = nil,
        name: String,
        quantity: Int = 1,
        isEssential: Bool = false,
        isChecked: Bool = false,
        luggageID: UUID? = nil,
        unitLiters: Double? = nil,
        isCustom: Bool = false
    ) {
        self.id = id
        self.catalogID = catalogID
        self.name = name
        self.quantity = max(1, quantity)
        self.isEssential = isEssential
        self.isChecked = isChecked
        self.luggageID = luggageID
        self.unitLiters = unitLiters
        self.isCustom = isCustom
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case catalogID
        case name
        case quantity
        case isEssential
        case isChecked
        case luggageID
        case unitLiters
        case isCustom
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(UUID.self, forKey: .id)
        self.catalogID = try container.decodeIfPresent(String.self, forKey: .catalogID)
        self.name = try container.decode(String.self, forKey: .name)
        self.quantity = max(1, try container.decode(Int.self, forKey: .quantity))
        self.isEssential = try container.decode(Bool.self, forKey: .isEssential)
        self.isChecked = try container.decode(Bool.self, forKey: .isChecked)
        self.luggageID = try container.decodeIfPresent(UUID.self, forKey: .luggageID)
        self.unitLiters = try container.decodeIfPresent(Double.self, forKey: .unitLiters)
        self.isCustom = try container.decodeIfPresent(Bool.self, forKey: .isCustom) ?? false
    }
}
