//
//  GetItensResponse.swift
//  Malla
//
//  Created by Julio Sampaio on 27/11/26.
//

import Foundation

struct CreateItemResponse: Sendable {
    var id: UUID
    var name: String
    var quantity: Int
    var size: Double?
    var isEssencial: Bool
    
}
