//
//  ChecklistItem.swift
//  Malla
//
//  [NOVO] Item do checklist de uma viagem.
//
//  Por que existe (e por que não usamos `Items`/`TripItemModel` do Monge aqui):
//  - O checklist precisa de estado "marcado" (`isChecked`) e de duas listas independentes
//    (ida e volta) dentro da própria viagem. `Items`/`TripItemModel` modelam itens de uma
//    bagagem, sem `isChecked` e sem noção de ida/volta.
//  - Os modelos do Monge foram mantidos intactos (e seus testes seguem válidos); este struct
//    é independente de UI e de SwiftData e é persistido como JSON dentro de `TripModel`.
//

import Foundation

/// Pure domain template item produced by ``GenerateChecklistUseCase`` and evaluated by
/// ``CalculateLuggageOccupationUseCase``.
nonisolated struct ChecklistItem: Identifiable, Codable, Equatable, Sendable {
    var id: UUID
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
        name: String,
        quantity: Int = 1,
        isEssential: Bool = false,
        isChecked: Bool = false,
        luggageID: UUID? = nil,
        unitLiters: Double? = nil,
        isCustom: Bool = false
    ) {
        self.id = id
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
        self.name = try container.decode(String.self, forKey: .name)
        self.quantity = max(1, try container.decode(Int.self, forKey: .quantity))
        self.isEssential = try container.decode(Bool.self, forKey: .isEssential)
        self.isChecked = try container.decode(Bool.self, forKey: .isChecked)
        self.luggageID = try container.decodeIfPresent(UUID.self, forKey: .luggageID)
        self.unitLiters = try container.decodeIfPresent(Double.self, forKey: .unitLiters)
        self.isCustom = try container.decodeIfPresent(Bool.self, forKey: .isCustom) ?? false
    }
}
