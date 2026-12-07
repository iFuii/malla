//
//  Date+Parsing.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 03/12/26.
//

import Foundation

extension Date {
    
    /// Formats the `Date` as a calendar date string.
    ///
    /// - Returns: A `String` formatted as `dd-MM-yyyy` (e.g., `"06-12-2026"`).
    func toStringCleanDate() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd-MM-yyyy"
        return formatter.string(from: self)
    }
    
    /// Formats the `Date` as a 24-hour time string.
    ///
    /// - Returns: A `String` formatted as `HH:mm` (e.g., `"23:45"`).
    func toStringCleanTime() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: self)
    }
}
