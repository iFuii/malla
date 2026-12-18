//
//  RangeCalendarNavigationTests.swift
//  Malla
//
//  Created by Pedro Canute on 18/12/26.
//

import Foundation
import Testing
@testable import Malla

/// Unit tests for month and year navigation in the range calendar.
@Suite("Range Calendar Navigation")
@MainActor
struct RangeCalendarNavigationTests {
    @Test("It should return only December when today is in December")
    func availableMonthsInDecember() throws {
        // Arrange
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: 0))
        
        let today = try #require(
            calendar.date(from: DateComponents(
                year: 2026,
                month: 12,
                day: 18
                ))
        )
        let navigation = RangeCalendarNavigation(calendar: calendar, today: today)
        
        // Act
        let months = navigation.availableMonths(for: today)
        
        // Assert
        #expect(months.count == 1)
        
        let firstMonth = try #require(months.first)
        
        #expect(calendar.component(.month, from: firstMonth) == 12)
        #expect(calendar.component(.year, from: firstMonth) == 2026)
        #expect(calendar.component(.day, from: firstMonth) == 1)
    }
}
