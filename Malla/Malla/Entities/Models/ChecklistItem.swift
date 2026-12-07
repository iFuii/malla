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

    init(id: UUID = UUID(), name: String, quantity: Int = 1, isEssential: Bool = false,
         isChecked: Bool = false, luggageID: UUID? = nil) {
        self.id = id
        self.name = name
        self.quantity = max(1, quantity)
        self.isEssential = isEssential
        self.isChecked = isChecked
        self.luggageID = luggageID
    }
}
