//
//  CreateItemRequest.swift
//  Malla
//
//  Created by Julio Sampaio on 27/11/26.
//

import Foundation

/// Input of ``CreateItemUseCase``.
///
/// [CHANGED] `trip` and `luggage` (SwiftData models) were replaced by `luggageID`, and `isReturn`
/// was added. The presentation layer can now build a request without importing SwiftData, and the
/// trip is derived by the repository from the luggage.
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
    /// The luggage that owns the new item.
    var luggageID: UUID

    init(
        id: UUID = UUID(),
        name: String,
        quantity: Int = 1,
        size: Double? = nil,
        isEssencial: Bool = false,
        isReturn: Bool = false,
        isCustom: Bool = false,
        luggageID: UUID
    ) {
        self.id = id
        self.name = name
        self.quantity = quantity
        self.size = size
        self.isEssencial = isEssencial
        self.isReturn = isReturn
        self.isCustom = isCustom
        self.luggageID = luggageID
    }
}
