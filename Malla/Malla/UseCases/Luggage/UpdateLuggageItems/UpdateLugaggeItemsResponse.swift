//
//  UpdateLuggageItemsRequest.swift
//  Malla
//
//  Created by Julio Sampaio on 29/11/26.
//

import Foundation

struct UpdateLuggageItemsRequest: Equatable, Sendable {
    var lugaggeID: UUID
    var items: [Items]
}
