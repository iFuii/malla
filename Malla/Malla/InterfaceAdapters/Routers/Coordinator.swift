//
//  Coordinator.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 26/11/26.
//
import SwiftUI
import Observation
import UIKit

@Observable
@MainActor
final class Coordinator: CoordinatorProtocol {

    // Navigation paths

    var tripPath = NavigationPath()
    var luggagePath = NavigationPath()
    var searchPath = NavigationPath()

    var sheet: AppRouter?

    var currentTab: TabModel = .trip

    // [NOVO] Estado de navegação/UI global da aba Buscar e da splash.
    var searchText = ""
    var isSearchPresented = false
    var isShowingSplash = true
    //  Dependencies

//    private let tripListPresenter: TripListPresenter
//
//    init(
//        tripRepository: TripRepository = EmptyTripRepository()
//    ) {
//        let getTrips = GetTripsUseCase(
//            repository: tripRepository
//        )
//
//        self.tripListPresenter = TripListPresenter(
//            getTrips: getTrips
//        )
//    }

    // Active Navigation Path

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

    // Navigation Methods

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

    // MARK: [NOVO] Fluxos de navegação usados pelo checklist

    /// Depois de gerar a lista, troca a tela de formulário pelo checklist numa única atualização
    /// (limpar e dar push em sequência causa corrida no `NavigationStack`).
    func showTripDetails(_ id: UUID) {
        currentTab = .trip
        pop()
        push(.tripDetails(id))
    }

    /// Alerta de confirmação "Terminou de arrumar suas malas?" (lista de ida).
    func confirmFinishPacking(onBackToList: @escaping @MainActor () -> Void,
                              onFinish: @escaping @MainActor () -> Void) {
        let alert = UIAlertController(
            title: "Terminou de arrumar suas malas?",
            message: "Ao confirmar, sua lista de ida será fechada e não poderá mais ser editada. Você ainda poderá adicionar itens à lista de volta.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Voltar à lista", style: .cancel) { _ in onBackToList() })
        let finish = UIAlertAction(title: "Finalizar", style: .default) { _ in onFinish() }
        alert.addAction(finish)
        alert.preferredAction = finish

        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        var presenter = scene?.windows.first(where: \.isKeyWindow)?.rootViewController
        while let presented = presenter?.presentedViewController { presenter = presented }
        presenter?.present(alert, animated: true)
    }

    func finishSplash() { isShowingSplash = false }

    // Sheets

    func presentSheet(_ route: AppRouter) {
        sheet = route
    }

    func dismissSheet() {
        sheet = nil
    }
}
