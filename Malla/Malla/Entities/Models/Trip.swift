//
//  Trip.swift
//  Malla
//
//  Created by Julio Sampaio on 27/11/26.
//

import Foundation

struct Trip: Identifiable, Equatable, Sendable {
    let id: UUID
    let name: String
    let date: Date
    let photoData: Data?
    let type: TripType
    let duration: Int
    let recurrence: RecurrenceModel?
    let ufOrigin: UFModel
    let ufDestination: UFModel
    let origin: String
    let destination: String
}
