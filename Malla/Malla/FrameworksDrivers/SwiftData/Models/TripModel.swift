//
//  TripModel.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 27/11/26.
//

import Foundation
import SwiftData

@Model
final class TripModel {
    
    var id: UUID
    var name: String
    var date: Date
    var UFPicture: UFModel
    var type: TripType
    var luggage: [UUID]?
    
    @Relationship(deleteRule: .cascade, inverse: \ReminderModel.trip)
    var reminders: [ReminderModel]? = []
    
    var duration: Int
    var recurrence: RecurrenceModel?
    var ufOrigin: UFModel
    var ufDestination: UFModel
    var origin: String
    var destination: String

    // [NOVO] Campos opcionais com default `nil`: o SwiftData faz migração leve em bases já
    // existentes (colunas novas anuláveis) e os testes que chamam `TripModel(...)` sem esses
    // parâmetros continuam compilando.
    // Checklist de ida/volta guardado como JSON de `[ChecklistItem]`. Motivo: `TripItemModel`
    // (Monge) não tem estado "marcado" nem a noção de lista de ida e de volta.
    var checklistData: Data? = nil
    var returnChecklistData: Data? = nil
    var isReturnCompleted: Bool? = nil
    // [NOVO] Ida e volta (`true`) ou só ida (`false`). Opcional com default `nil` pelo mesmo
    // motivo dos campos acima (migração leve). `nil` em bases antigas é lido como `true`.
    var isRoundTrip: Bool? = nil
    
    
    
    init(
        id: UUID,
        name: String,
        date: Date,
        UFPicture: UFModel,
        type: TripType,
        luggage: [UUID]? = nil,
        reminders: [ReminderModel]? = nil,
        duration: Int,
        recurrence: RecurrenceModel? = nil,
        ufOrigin: UFModel,
        ufDestination: UFModel,
        origin: String,
        destination: String,
        checklistData: Data? = nil,
        returnChecklistData: Data? = nil,
        isReturnCompleted: Bool? = nil,
        isRoundTrip: Bool? = nil
    ) {
        self.id = id
        self.name = name
        self.date = date
        self.UFPicture = UFPicture
        self.type = type
        self.luggage = luggage
        self.reminders = reminders
        self.duration = duration
        self.recurrence = recurrence
        self.ufOrigin = ufOrigin
        self.ufDestination = ufDestination
        self.origin = origin
        self.destination = destination
        self.checklistData = checklistData
        self.returnChecklistData = returnChecklistData
        self.isReturnCompleted = isReturnCompleted
        self.isRoundTrip = isRoundTrip
    }
    
    
}

