//
//  TripRepeatChoice.swift
//  Malla
//
//  Created by Julio Sampaio on 08/12/26.
//


/// User-selectable recurrence option shown in the trip planning form.
enum TripRepeatChoice: String, CaseIterable, Identifiable {
    case never = "Nunca"
    case daily = "Todos os dias"
    case weekly = "Todas as semanas"
    case monthly = "Todos os meses"
    case yearly = "Todos os anos"
    
    /// Stable identifier backed by the Portuguese display raw value.
    var id: String { rawValue }
    
    /// Maps a persisted domain ``RecurrenceModel`` into its corresponding UI choice.
    ///
    /// - Parameter recurrence: Stored recurrence value, or `nil` when non-recurring.
    init(recurrence: RecurrenceModel?) {
        switch recurrence {
            case .daily: self = .daily
            case .weekly: self = .weekly
            case .monthly: self = .monthly
            case .yearly: self = .yearly
            case nil: self = .never
        }
    }
}