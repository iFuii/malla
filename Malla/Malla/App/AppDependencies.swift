//
//  AppDependencies.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 03/12/26.
//

import Foundation
import SwiftData

/// Concrete platform dependencies entering the app through the Composition Root.
///
/// Groups the SwiftData-backed repositories and external services constructed from the shared
/// `ModelContainer` so ``AppViewFactory`` can wire use cases without exposing framework details.
struct AppDependencies {

    let tripRepository: any TripRepository
    let luggageRepository: any LuggageRepository
    let reminderRepository: any ReminderRepository
    let tripLuggageRepository: any TripLuggageRepository
    let tripItemsRepository: any TripItemsRepository
    let cityService: any CityServiceProtocol
    let notificationScheduler: any NotificationSchedulerProtocol
    
    init(
        tripRepository: any TripRepository,
        luggageRepository: any LuggageRepository,
        tripItemsRepository: any TripItemsRepository,
        reminderRepository: any ReminderRepository,
        tripLuggageRepository: any TripLuggageRepository,
        cityService: any CityServiceProtocol = IBGEService(),
        notificationScheduler: any NotificationSchedulerProtocol = LocalNotificationService()
    ) {
        self.tripRepository = tripRepository
        self.luggageRepository = luggageRepository
        self.tripItemsRepository = tripItemsRepository
        self.reminderRepository = reminderRepository
        self.tripLuggageRepository = tripLuggageRepository
        self.cityService = cityService
        self.notificationScheduler = notificationScheduler
    }

    static func live(modelContainer: ModelContainer) -> AppDependencies {
        AppDependencies(
            tripRepository: SwiftDataTripRepository(modelContainer: modelContainer),
            luggageRepository: SwiftDataLuggageRepository(modelContainer: modelContainer),
            tripItemsRepository: SwiftDataTripItemsRepository(modelContainer: modelContainer),
            reminderRepository: SwiftDataReminderRepository(modelContainer: modelContainer),
            tripLuggageRepository: SwiftDataTripLuggageRepository(modelContainer: modelContainer),
            cityService: IBGEService(),
            notificationScheduler: LocalNotificationService()
        )
    }
}
