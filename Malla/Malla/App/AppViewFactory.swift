import SwiftUI

/// Monta cada tela com suas dependências. Não controla navegação.
struct AppViewFactory {

    let dependencies: AppDependencies

    // MARK: Presenters

    func makeTripListPresenter() -> TripListPresenter {
        TripListPresenter(
            getTrips: GetTripsUseCase(
                repository: dependencies.tripRepository
            )
        )
    }

    // MARK: Views
    // TODO: Retirar os placeholders e inserir as telas do app seguindo os parâmetros da arquitetura do projeto
    @ViewBuilder
    func makeView(for route: AppRouter) -> some View {

        switch route {

        case .tripHome:

            TripListView(
                presenter: makeTripListPresenter()
            )

        case .luggageHome:

            BagsView()

        case .createTrip:
        
            PlaceholderView(
                title: "Nova Viagem",
                description: "Implementar formulário de criação de viagem."
            )

        case .tripDetails(let id):

            PlaceholderView(
                title: "Detalhes da Viagem",
                description: "Implementar checklist e detalhes da viagem. ID: \(id)"
            )

        case .bagDetails(let id):

            PlaceholderView(
                title: "Detalhes da Bagagem",
                description: "Implementar detalhes da bagagem. ID: \(id)"
            )
        }
    }
}
