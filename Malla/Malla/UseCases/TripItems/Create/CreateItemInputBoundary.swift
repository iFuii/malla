//
//  CreateItemInputBoundary.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 30/11/26.
//

import Foundation

protocol CreateItemInputBoundary: Sendable {
    func execute(_ request: CreateItemRequest) async throws -> CreateItemResponse
}
