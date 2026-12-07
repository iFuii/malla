//
//  Reminder.swift
//  Malla
//
//  Created by Julio Sampaio on 29/11/26.
//

import Foundation
import SwiftUI

/// [NOVO] Antecedência do alerta escolhida no formulário de viagem.
/// O `rawValue` é o texto exibido e também o que é gravado em `ReminderModel.offsetRawValue`.
nonisolated enum TripReminderOffset: String, Codable, CaseIterable, Identifiable, Sendable {
    case none = "Nenhum"
    case atTime = "Na hora do evento"
    case fiveMinutes = "5 minutos antes"
    case tenMinutes = "10 minutos antes"
    case fifteenMinutes = "15 minutos antes"
    case thirtyMinutes = "30 minutos antes"
    case oneHour = "1 hora antes"
    case twoHours = "2 horas antes"
    case oneDay = "1 dia antes"
    case twoDays = "2 dias antes"
    case oneWeek = "1 semana antes"

    var id: String { rawValue }

    /// Minutos de antecedência (`nil` = sem alerta).
    var minutes: Int? {
        switch self {
        case .none: return nil
        case .atTime: return 0
        case .fiveMinutes: return 5
        case .tenMinutes: return 10
        case .fifteenMinutes: return 15
        case .thirtyMinutes: return 30
        case .oneHour: return 60
        case .twoHours: return 120
        case .oneDay: return 1_440
        case .twoDays: return 2_880
        case .oneWeek: return 10_080
        }
    }
}

/// [ALTERADO] Base do Júlio. Mudanças:
/// - `Equatable, Sendable`: `Trip` agora carrega `[Reminder]` e precisa ser `Equatable`/`Sendable`.
/// - `offset` (opcional, default `nil`): antecedência do alerta. É opcional e vem por último no
///   `init` com default, então os testes do Monge/Júlio (`Reminder(id:date:time:title:...)`)
///   continuam compilando sem alteração.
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
