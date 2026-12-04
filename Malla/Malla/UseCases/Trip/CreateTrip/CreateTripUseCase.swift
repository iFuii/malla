//
//  CreateTripUseCase.swift
//  Malla
//
//  Created by Julio Sampaio on 03/12/26.
//

import Foundation


final class CreateTripUseCase: CreateTripInputBoundary, Sendable {
    
    private let reminderRepository: any ReminderRepository
    private let tripRepository: any TripRepository
    
    init(
        reminderRepository: any ReminderRepository,
        tripRepository: any TripRepository
    ) {
        self.reminderRepository = reminderRepository
        self.tripRepository = tripRepository
    }
    
    private func combine(date: Date) -> Date {
        let calendar = Calendar.current
        let dateComponents = calendar.dateComponents([.year, .month, .day], from: date)
        
        var combined = DateComponents()
        combined.year = dateComponents.year
        combined.month = dateComponents.month
        combined.day = dateComponents.day
        
        return calendar.date(from: combined) ?? date
    }
    
    
    
    func createTrip(_ trip: Trip) async throws {
        let trimmedTitle = trip.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            throw TripError.emptyName
        }
        
        let scheduledDate = combine(date: trip.date)
        guard scheduledDate >= Date.now else {
            throw TripError.dateNotAllowed
        }
        
        let tripEntity = Trip(
            name: trip.name,
            date: trip.date,
            ufPicture: trip.ufPicture,
            type: trip.type,
            duration: trip.duration, 
            recurrence: trip.recurrence,
            ufOrigin: trip.ufOrigin,
            ufDestination: trip.ufDestination,
            origin: trip.origin,
            destination: trip.destination
        )
        
        let savedTrip = try await tripRepository.create(tripEntity)
        
    }

    
}
