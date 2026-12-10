//
//  Reminder.swift
//  Malla
//
//  Created by Julio Sampaio on 29/11/26.
//

import Foundation

/// Alert lead-time option chosen when configuring a trip reminder.
///
/// The `rawValue` is used both for display and for persistence in ``ReminderModel``.
nonisolated enum TripReminderOffset: String, Codable, CaseIterable, Identifiable, Sendable {
    case none = "Nenhum"
    case oneDay = "1 dia antes"
    case twoDays = "2 dias antes"
    case oneWeek = "7 dias antes"
    case twoWeeks = "14 dias antes"
    case oneMonth = "1 mês antes"
    case twoMonths = "2 meses antes"
    case threeMonths = "3 meses antes"
    case sixMonths = "6 meses antes"
    

    var id: String { rawValue }

    /// Lead time in minutes before the event, or `nil` when no alert is scheduled.
    var minutes: Int? {
        switch self {
        case .none: return nil
        case .oneDay: return 1_440
        case .twoDays: return 2_880
        case .oneWeek: return 10_080
        case .twoWeeks: return 20_160
        case .oneMonth: return 777_600
        case .twoMonths: return 1_555_200
        case .threeMonths: return 3_110_400
        case .sixMonths: return 6_220_800
        }
    }
}

/// Pure domain entity representing a reminder scheduled for a trip.
nonisolated struct Reminder: Identifiable, Equatable, Sendable {
    var id: UUID
    var date: Date
    var time: Date
    var title: String
    var reminderDescription: String
    var tripID: UUID
    var offset: TripReminderOffset?
    
    init(
        id: UUID,
        date: Date,
        time: Date,
        title: String,
        reminderDescription: String,
        tripID: UUID,
        offset: TripReminderOffset? = nil
    ) {
        self.id = id
        self.date = date
        self.time = time
        self.title = title
        self.reminderDescription = reminderDescription
        self.tripID = tripID
        self.offset = offset
    }
}
