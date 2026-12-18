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
    
    // MARK: - Helpers

    /// Creates a calendar navigation instance with a simulated current date.
    private func makeSUT(year: Int, month: Int, day: Int) throws -> (
        sut: RangeCalendarNavigation,
        calendar: Calendar,
        today: Date
    ) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: 0))

        let today = try #require(
            calendar.date(from: DateComponents(
                year: year,
                month: month,
                day: day
            ))
        )

        let sut = RangeCalendarNavigation(
            calendar: calendar,
            today: today
        )

        return (sut, calendar, today)
    }

    // MARK: - Tests
    
    @Test("It should return only December when today is in December")
    func availableMonthsInDecember() throws {
        // Arrange
        let (sut, calendar, today) = try makeSUT(year: 2026, month: 12,day: 18)
        
        // Act
        let months = sut.availableMonths(for: today)
        
        // Assert
        #expect(months.count == 1)
        
        let firstMonth = try #require(months.first)
        
        #expect(calendar.component(.month, from: firstMonth) == 12)
        #expect(calendar.component(.year, from: firstMonth) == 2026)
        #expect(calendar.component(.day, from: firstMonth) == 1)
    }
    
    @Test("It should return the available months for the displayed year",
          arguments: [
            (2025, [Int]()),
            (2026, Array(6...12)),
            (2027, Array(1...12)),
            (2028, Array(1...12))
          ])
    func availableMonthsForYear(year: Int, expectedMonths: [Int]) throws {

        // Arrange
        let (sut, calendar, _) = try makeSUT(year: 2026, month: 6, day: 18)

        let displayedMonth = try #require(calendar.date(from: DateComponents(year: year, month: 1,day: 1)))

        // Act
        let months = sut.availableMonths(for: displayedMonth)

        // Assert
        let returnedMonths = months.map {
            calendar.component(.month, from: $0)
        }

        #expect(returnedMonths == expectedMonths)
        #expect(months.allSatisfy {
            calendar.component(.year, from: $0) == year
        })

        #expect(months.allSatisfy {
            calendar.component(.day, from: $0) == 1
        })
    }
    
    @Test("It should expand the available years as needed",
          arguments: [
            (2026, 2036),
            (2030, 2036),
            (2035, 2036),
            (2036, 2037),
            (2040, 2041)
          ])
    func availableYearsForDisplayedYear(year: Int, expectedUpperBound: Int) throws {

        // Arrange
        let (sut, calendar, _) = try makeSUT(year: 2026, month: 6, day: 18)

        let displayedMonth = try #require(calendar.date(from: DateComponents(year: year, month: 1, day: 1)))

        // Act
        let years = sut.availableYears(for: displayedMonth)

        // Assert
        #expect(years.lowerBound == 2026)
        #expect(years.upperBound == expectedUpperBound)
    }
    
    @Test("It should preserve the month or adjust it to the current month",
          arguments: [
            (3, 2027, 3),
            (3, 2026, 6),
            (5, 2026, 6),
            (6, 2026, 6),
            (7, 2026, 7),
            (12, 2030, 12)
          ])
    func changingDisplayedYear(originalMonth: Int, selectedYear: Int, expectedMonth: Int) throws {

        // Arrange
        let (sut, calendar, _) = try makeSUT(year: 2026, month: 6, day: 18)

        let displayedMonth = try #require(calendar.date(from: DateComponents(year: 2028, month: originalMonth, day: 1)))

        // Act
        let result = sut.changingYear(of: displayedMonth, to: selectedYear)

        // Assert
        #expect(calendar.component(.year, from: result) == selectedYear)
        #expect(calendar.component(.month, from: result) == expectedMonth)
        #expect(calendar.component(.day, from: result) == 1)
        
        let availableMonths = sut.availableMonths(for: result)

        #expect(availableMonths.contains(result))
    }
}
