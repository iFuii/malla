//
//  Untitled.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 27/11/26.
//

import Foundation

protocol TripRepository: Sendable{
    func add(trip: CreateTripRequest)
    func delete(tripId: UUID)
    // func deleteAllReminders(_ Reminder:[ReminderModel])// TODO: mudar o tipo do aray
    func update(tripId: UUID)
    func get() -> [GetTripResponse]
}
