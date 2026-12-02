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
    var photo: Data
    var type: TripType
    var luggage: [UUID]?
    var itens: [ItemModel]?
    
    @Relationship(deleteRule: .cascade, inverse: \ReminderModel.trip)
    var reminders: [ReminderModel]? = []
    
    var duration: Int
    var recurrence: RecurrenceModel?
    var ufOrigin:  UFModel
    var ufDestination: UFModel
    var origin: String
    var destination: String
    
    
    
    init(
        id: UUID,
        name: String,
        date: Date,
        photo: Data,
        type: TripType,
        luggage: [UUID]? = nil,
        itens: [ItemModel],
        reminders: [ReminderModel]? = nil,
        duration: Int,
        recurrence: RecurrenceModel? = nil,
        ufOrigin: UFModel,
        ufDestination: UFModel,
        origin: String,
        destination: String
    ) {
        self.id = id
        self.name = name
        self.date = date
        self.photo = photo
        self.type = type
        self.luggage = luggage
        self.itens = itens
        self.reminders = reminders
        self.duration = duration
        self.recurrence = recurrence
        self.ufOrigin = ufOrigin
        self.ufDestination = ufDestination
        self.origin = origin
        self.destination = destination
    }
    
    
}

