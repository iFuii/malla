//
//  Coordinator.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 26/11/26.
//
import SwiftUI
import Observation

@MainActor
@Observable
final class Cordinator: CoordinatorProtocol {

    // MARK: Navigation Paths

    var tripPath = NavigationPath()
    var luggagePath = NavigationPath()
    var searchPath = NavigationPath()

    var sheet: AppRouter?

    var currentTab: TabModel = .trip

    // MARK: Dependencies

    private let tripListPresenter: TripListPresenter

    init(
        tripRepository: TripRepository = EmptyTripRepository()
    ) {
        let getTrips = GetTripsUseCase(
            repository: tripRepository
        )

        self.tripListPresenter = TripListPresenter(
            getTrips: getTrips
        )
    }

    // MARK: Active Navigation Path

    var path: NavigationPath {

        get {
            switch currentTab {
            case .trip:
                return tripPath

            case .luggage:
                return luggagePath

            case .search:
                return searchPath
            }
        }

        set {
            switch currentTab {
            case .trip:
                tripPath = newValue

            case .luggage:
                luggagePath = newValue

            case .search:
                searchPath = newValue
            }
        }
    }

    // MARK: Navigation Methods

    func push(_ route: AppRouter) {

        switch currentTab {

        case .trip:
            tripPath.append(route)

        case .luggage:
            luggagePath.append(route)

        case .search:
            searchPath.append(route)
        }
    }

    func pop() {

        switch currentTab {

        case .trip:
            if !tripPath.isEmpty {
                tripPath.removeLast()
            }

        case .luggage:
            if !luggagePath.isEmpty {
                luggagePath.removeLast()
            }

        case .search:
            if !searchPath.isEmpty {
                searchPath.removeLast()
            }
        }
    }

    func pop(count: Int) {

        guard count > 0 else { return }

        for _ in 0..<count {
            pop()
        }
    }

    func popToRoot() {

        switch currentTab {

        case .trip:
            tripPath = NavigationPath()

        case .luggage:
            luggagePath = NavigationPath()

        case .search:
            searchPath = NavigationPath()
        }
    }

    // MARK: Sheets

    func presentSheet(_ route: AppRouter) {
        sheet = route
    }

    func dismissSheet() {
        sheet = nil
    }

    // MARK: View Factory

    @ViewBuilder
    func build(_ route: AppRouter) -> some View {

        switch route {

        case .tripHome:

            TripListView(
                presenter: tripListPresenter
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
