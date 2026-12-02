import Foundation

/// Composition Root: único lugar que escolhe as implementações concretas.
struct AppDependencies {

    let tripRepository: TripRepository

    /// Dependências usadas pelo app em execução.
    static var live: AppDependencies {
        AppDependencies(
            // TODO: Trocar quando existir o SwiftDataTripRepository.
            tripRepository: EmptyTripRepository()
        )
    }
}
