//
//  Items.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 30/11/26.
//

import Foundation

/// Item de uma bagagem, do checklist de ida e do checklist de volta.
///
/// [ALTERADO] Virou valor puro: saíram `trip` e `luggage` (modelos SwiftData) e entraram
/// `isChecked`, `isReturn` e `luggageID`. Agora a camada de apresentação monta um `Items` sem
/// importar SwiftData, e o vínculo com viagem/bagagem fica no `TripItemModel`.
///
/// [ALTERADO] `isChecked` é o estado do checklist e `isReturn` diz em qual lista o item está
/// (ida ou volta). Os dois eram responsabilidade do `ChecklistItem` em JSON dentro do `TripModel`.
nonisolated struct Items: Identifiable, Sendable, Equatable {

    var id: UUID
    var name: String
    var quantity: Int
    var size: Double?
    /// Item essencial (alimenta a seção "Essenciais" do checklist).
    var isEssencial: Bool
    /// Marcado no checklist.
    var isChecked: Bool
    /// `false` = lista de ida; `true` = lista de volta.
    var isReturn: Bool
    /// `true` quando o item foi adicionado manualmente pelo usuário (sem cálculo de ocupação).
    var isCustom: Bool
    /// Bagagem dona do item.
    var luggageID: UUID?

    init(
        id: UUID = UUID(),
        name: String,
        quantity: Int = 1,
        size: Double? = nil,
        isEssencial: Bool = false,
        isChecked: Bool = false,
        isReturn: Bool = false,
        isCustom: Bool = false,
        luggageID: UUID? = nil
    ) {
        self.id = id
        self.name = name
        self.quantity = quantity
        self.size = size
        self.isEssencial = isEssencial
        self.isChecked = isChecked
        self.isReturn = isReturn
        self.isCustom = isCustom
        self.luggageID = luggageID
    }
}
