//
//  Coordinator.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 26/11/26.
//
import SwiftUI
import Observation
import UIKit

/// Maneges tab-based navigation stacks and modal sheet presentation across the app.
///
/// `Coordinator` maintains an independent `NavigationPath` for each tab defined in ``TabModel``.
/// Navigation actions such as ``push(_:)`` and  ``pop()`` automatically target the stack
///
///  - Important: Isolated to `@MainActor` because it drives SwiftUI  navigation state.

@Observable
@MainActor
final class Coordinator: CoordinatorProtocol {

    //MARK: - Navigation paths
    
    /// The navigation stack for Trip tab.
    var tripPath = NavigationPath()
    
    /// The navigation stack for Luggage tab.
    var luggagePath = NavigationPath()
    
    /// The navigation stack for Search tab.
    var searchPath = NavigationPath()

    var sheet: AppRouter?

    /// The current selected tab in the root `TabView`.
    var currentTab: TabModel = .trip

    /// Text typed in the search bar.
    var searchText = ""
    var isSearchPresented = false
    var isShowingSplash = true

    /// The active `NavigationPath` corresponding to ``currentTab``
    ///
    /// Reading or mutating this property forwards directly to ``tripPath``,
    /// ``luggagePath``, or ``searchPath`` depending on the selected tab.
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

    //MARK: - Navigation Methods

    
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

    /// Removes multiples elements from the active tab's navigation stack
    ///
    /// - Parameter count: The number of views will be remove. Value less than or equal to `0` are ignored.
    /// - Note: If `count` exceeds the current stack depth, the stack safely stops at its root.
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

    // MARK: Fluxos de navegação usados pelo checklist

    /// Depois de gerar a lista, troca a tela de formulário pelo checklist numa única atualização
    /// (limpar e dar push em sequência causa corrida no `NavigationStack`).
    func showTripDetails(_ id: UUID) {
        currentTab = .trip
        pop()
        push(.tripDetails(id))
    }

    /// Navega diretamente para os detalhes da viagem ao tocar em uma notificação local.
    ///
    /// - Parameter id: Identificador único da viagem associada à notificação.
    func openTripFromNotification(_ id: UUID) {
        isShowingSplash = false
        sheet = nil
        currentTab = .trip
        tripPath = NavigationPath()
        tripPath.append(AppRouter.tripDetails(id))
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

    //MARK: - Sheets

    
    func presentSheet(_ route: AppRouter) {
        sheet = route
    }
    
   
    func dismissSheet() {
        sheet = nil
    }
}
