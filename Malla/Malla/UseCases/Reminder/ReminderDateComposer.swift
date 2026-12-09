//
//  ReminderDateComposer.swift
//  Malla
//

import Foundation

/// Utility shared by reminder use cases to combine separate calendar date and wall-clock time
/// values into a single scheduled `Date`.
nonisolated enum ReminderDateComposer {

    /// Combines the year/month/day components of `date` with the hour/minute components of `time`.
    ///
    /// - Parameters:
    ///   - date: Reference calendar date.
    ///   - time: Reference wall-clock time.
    /// - Returns: A combined `Date`, falling back to `date` if component composition fails.
    static func combine(date: Date, time: Date) -> Date {
        let calendar = Calendar.current
        let dateComponents = calendar.dateComponents([.year, .month, .day], from: date)
        let timeComponents = calendar.dateComponents([.hour, .minute], from: time)

        var combined = DateComponents()
        combined.year = dateComponents.year
        combined.month = dateComponents.month
        combined.day = dateComponents.day
        combined.hour = timeComponents.hour
        combined.minute = timeComponents.minute

        return calendar.date(from: combined) ?? date
    }
}
