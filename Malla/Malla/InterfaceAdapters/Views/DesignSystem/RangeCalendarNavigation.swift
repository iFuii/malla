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
}
