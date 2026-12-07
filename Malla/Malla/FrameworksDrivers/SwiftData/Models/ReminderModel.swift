//
//  RemindeModel.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 27/11/26.
//

import Foundation
import SwiftData

@Model
final class ReminderModel{
   
    var id: UUID
    var date: Date
    var time: Date
    var title: String
    var reminderDescription: String?
    // [NOVO] Antecedência do alerta (`TripReminderOffset.rawValue`). Opcional para não quebrar
    // bases já criadas nem os testes que constroem `ReminderModel` sem esse campo.
    var offsetRawValue: String?
    var trip: TripModel
    
    
    init(
        id: UUID,
        date: Date,
        time: Date,
        title: String,
        reminderDescription: String? = nil,
        trip: TripModel,
        offsetRawValue: String? = nil
    ) {
        self.id = id
        self.date = date
        self.time = time
        self.title = title
        self.reminderDescription = reminderDescription
        self.trip = trip
        self.offsetRawValue = offsetRawValue
    }
    
}
