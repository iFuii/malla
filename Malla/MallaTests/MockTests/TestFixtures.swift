//
//  TestFixtures.swift
//  MallaTests
//
//  Builders and helpers shared by the ViewModel and View tests.
//

import Foundation
@testable import Malla

@MainActor
enum Fixture {
    static func luggage(name: String = "Carry On", liters: LitersModel = .m) -> Luggage {
        Luggage(id: UUID(), name: name, liters: liters, occupation: 1.0)
    }

    static func trip(
        id: UUID = UUID(),
        destination: String = "Rio de Janeiro",
        type: TripType = .freeTime,
        duration: Int = 3,
        luggageIDs: [UUID] = [],
        items: [ChecklistItem] = [],
        returnItems: [ChecklistItem]? = nil,
        isReturnCompleted: Bool = false
    ) -> Trip {
        Trip(
            id: id,
            name: destination,
            date: Calendar.current.startOfDay(for: .now).addingTimeInterval(10 * 86_400),
            ufPicture: .rj,
            type: type,
            duration: duration,
            ufOrigin: .sp,
            ufDestination: .rj,
            origin: "São Paulo",
            destination: destination,
            luggageIDs: luggageIDs,
            items: items,
            returnItems: returnItems,
            isReturnCompleted: isReturnCompleted
        )
    }
}

/// Polls until `condition` is true. Used for debounced and view-driven asynchronous work.
///
/// - Returns: `false` if the timeout expired first.
@MainActor
func waitUntil(timeout: Duration = .seconds(3), _ condition: () -> Bool) async throws -> Bool {
    let clock = ContinuousClock()
    let deadline = clock.now.advanced(by: timeout)
    while !condition() {
        if clock.now >= deadline { return false }
        try await Task.sleep(for: .milliseconds(20))
    }
    return true
}
