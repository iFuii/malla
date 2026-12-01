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
    var data: Date
    var title: String
    var reminderDescription: String?
    var trip: TripModel
    
    init(
        data: Date,
        title: String,
        reminderDescription: String? = nil,
        trip: TripModel
    ) {
        self.id = UUID()
        self.data = data
        self.title = title
        self.reminderDescription = reminderDescription
        self.trip = trip
    }
}
