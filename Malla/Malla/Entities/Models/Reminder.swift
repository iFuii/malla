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
    var date: Date
    var time: Date
    var title: String
    var reminderDescription: String
    var tripID: UUID
}
