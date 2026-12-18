//
//  RangeCalendarNavigation.swift
//  Malla
//
//  Created by Pedro Canute on 18/12/26.
//

import Foundation

/// Provides date calculations for month and year navigation
/// in the range calendar.
struct RangeCalendarNavigation {
    let calendar: Calendar
    let today: Date
    
    func availableMonths(for month: Date) -> [Date] {
        guard let yearStart = calendar.dateInterval(of: .year, for: month)?.start,
              let months = calendar.range(of: .month, in: .year, for: month),
              let currentMonth = calendar.dateInterval(of: .month, for: today)?.start
                else { return [] }
        return months.compactMap { number in
            calendar.date(byAdding: .month, value: number - 1, to: yearStart)
        }
        .filter { $0 >= currentMonth }
    }
    
    /// Returns the selectable years starting from the current year.
    ///
    /// Includes the next ten years and expands the range as the
    /// displayed year approaches its upper bound.
    func availableYears(for month: Date) -> ClosedRange<Int> {
        let currentYear = calendar.component(.year, from: today)
        let displayedYear = calendar.component(.year, from: month)

        return currentYear...max(currentYear + 10, displayedYear + 1)
    }
    
    /// Returns the displayed month adjusted to the selected year.
    ///
    /// Preserves the original month whenever possible and prevents
    /// navigation to months preceding the current month.
    func changingYear(of month: Date, to newYear: Int) -> Date {
        var components = calendar.dateComponents([.year, .month],from: month)

        components.year = newYear

        guard let newDate = calendar.date(from: components),
              let currentMonth = calendar.dateInterval(of: .month, for: today)?.start else {
            return month
        }

        return max(newDate, currentMonth)
    }
}
