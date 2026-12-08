//
//  AppDependencies.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 03/12/26.
//

import Foundation
import SwiftData

/// Dependências concretas do app (camada Frameworks & Drivers entrando pela Composition Root).
///
/// [ALTERADO] Antes só tinha `tripRepository` apontando para `EmptyTripRepository` (TODO). Agora usa
/// os repositórios SwiftData reais do Júlio (viagem, lembrete) e do Leonardo (bagagem), todos
/// criados a partir do MESMO `ModelContainer` do app.
/// `EmptyTripRepository` continua no projeto para previews/testes.
struct AppDependencies {

    let tripRepository: any TripRepository
    let luggageRepository: any LuggageRepository
    let reminderRepository: any ReminderRepository
    let cityService: any CityServiceProtocol
    let tripItemsRepository: any TripItemsRepository

    
    init(
        tripRepository: any TripRepository,
        luggageRepository: any LuggageRepository,
        tripItemsRepository: any TripItemsRepository,
        reminderRepository: any ReminderRepository,
        cityService: any CityServiceProtocol = IBGEService()
    ) {
        self.tripRepository = tripRepository
        self.luggageRepository = luggageRepository
        self.tripItemsRepository = tripItemsRepository
        self.reminderRepository = reminderRepository
        self.cityService = cityService
    }

    static func live(modelContainer: ModelContainer) -> AppDependencies {
        AppDependencies(
            tripRepository: SwiftDataTripRepository(modelContainer: modelContainer),
            luggageRepository: SwiftDataLuggageRepository(modelContainer: modelContainer),
            tripItemsRepository: SwiftDataTripItemsRepository(modelContainer: modelContainer),
            reminderRepository: SwiftDataReminderRepository(modelContainer: modelContainer),
            cityService: IBGEService()
        )
    }
}
