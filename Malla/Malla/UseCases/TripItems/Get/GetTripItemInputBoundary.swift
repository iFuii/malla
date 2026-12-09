//
//  getTripItemBoundary.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 07/12/26.
//

import Foundation

/// Read boundary of the checklist items.
///
/// [CHANGED] It now takes every luggage of the trip plus the leg, because the checklist shows the
/// whole trip at once and filters by `isReturn` instead of by luggage.
protocol GetTripItemInputBoundary: Sendable {
    func get(luggages: [UUID], isReturn: Bool) async throws -> [Items]
}
