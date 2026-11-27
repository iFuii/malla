//
//  CreateTripRequest.swift
//  Malla
//
//  Created by Julio Sampaio on 27/11/26.
//

import Foundation
import SwiftUI

struct CreateTripRequest: Sendable {
    var name: String
    var deta: Data
    var photo: Data
    var lugagge: [UUID]?
    var itens: [ItemModel]
    var reminders: [ReminderModel]?
    var Duration: Int
    var Recurrence: RecurrenceModel?
    var UfoOrigin: UFModel
    var UfoDestination: UFModel
    var Origin: String
    var Destination: String
}
