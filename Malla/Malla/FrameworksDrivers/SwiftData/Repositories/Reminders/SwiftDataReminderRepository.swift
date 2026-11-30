//
//  SwiftDataReminderRepository.swift
//  Malla
//
//  Created by Julio Sampaio on 30/11/26.
//

import Foundation
import SwiftData

@ModelActor
actor SwiftDataReminderRepository: ReminderRepository {
    func create(reminder: Reminder) async throws {
        let tripID = reminder.trip.id
        let descriptor = FetchDescriptor<TripModel>(
            predicate: #Predicate { $0.id == tripID }
        )
        
        guard let tripModel = try modelContext.fetch(descriptor).first else {
            throw E
        }
    }
    
    func delete(id: UUID) async throws {
        
    }

    func update(_ reminder: Reminder) async throws {
        <#code#>
    }

    func deleteAll(tripID: UUID) async throws {
        <#code#>
    }


}
