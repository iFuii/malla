//
//  Reminder.swift
//  Malla
//
//  Created by Julio Sampaio on 29/11/26.
//

import Foundation
import SwiftUI

struct Reminder: Identifiable {
    var id: UUID
    var data: Data
    var time: Data
    var title: String
    var reminderDescription: String
    var trip: TripModel
}
