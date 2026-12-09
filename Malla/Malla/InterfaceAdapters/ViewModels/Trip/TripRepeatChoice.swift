//
//  TripRepeatChoice.swift
//  Malla
//
//  Created by Julio Sampaio on 08/12/26.
//


enum TripRepeatChoice: String, CaseIterable, Identifiable {
    case never = "Nunca"
    case daily = "Todos os dias"
    case weekly = "Todas as semanas"
    case monthly = "Todos os meses"
    case yearly = "Todos os anos"
    
    var id: String { rawValue }
    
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