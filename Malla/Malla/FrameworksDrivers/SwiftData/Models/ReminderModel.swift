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
    var time: Date
    var title: String
    var reminderDescription: String?
    var trip: TripModel
    
    init(data: Date, time: Date, title: String, reminderDescription: String?, trip: TripModel) {
        self.id = UUID()
        self.data = data
        self.time = time
        self.title = title
        self.reminderDescription = reminderDescription
        self.trip = trip
    }
}
