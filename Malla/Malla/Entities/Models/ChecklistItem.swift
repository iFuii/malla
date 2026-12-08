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

nonisolated struct ChecklistItem: Identifiable, Codable, Equatable, Sendable {
    var id: UUID
    var name: String
    var quantity: Int
    var isEssential: Bool
    var isChecked: Bool
    /// Bagagem (Luggage.id) em que o item está.
    var luggageID: UUID?
    /// Estimated unit volume in liters for catalog items, or `nil` when unknown.
    var unitLiters: Double?

    init(
        id: UUID = UUID(),
        name: String,
        quantity: Int = 1,
        isEssential: Bool = false,
        isChecked: Bool = false,
        luggageID: UUID? = nil,
        unitLiters: Double? = nil
    ) {
        self.id = id
        self.name = name
        self.quantity = max(1, quantity)
        self.isEssential = isEssential
        self.isChecked = isChecked
        self.luggageID = luggageID
        self.unitLiters = unitLiters
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case name
        case quantity
        case isEssential
        case isChecked
        case luggageID
        case unitLiters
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
    }
}
