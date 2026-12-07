//
//  Trip.swift
//  Malla
//
//  Created by Julio Sampaio on 27/11/26.
//

import Foundation

// TODO: passa o ID como parametro nos use cases
nonisolated struct Trip: Identifiable, Equatable, Sendable {
    let id: UUID
    let name: String
    let date: Date
    let ufPicture: UFModel
    let type: TripType
    let duration: Int
    let recurrence: RecurrenceModel?
    let ufOrigin: UFModel
    let ufDestination: UFModel
    let origin: String
    let destination: String
    
    init(
        id: UUID = UUID(),
        name: String,
        date: Date,
        ufPicture: UFModel,
        type: TripType,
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
        self.ufPicture = ufPicture
        self.type = type
        self.duration = duration
        self.recurrence = recurrence
        self.ufOrigin = ufOrigin
        self.ufDestination = ufDestination
        self.origin = origin
        self.destination = destination
    }
}
