//
//  Cordinator.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 26/11/26.
//
import SwiftUI
import Observation


@Observable
class Cordinator: CoordinatorProtocol {
    //para usar o coordinator na tela primeiro crie a variavel @Environment(Coordinator.self) private var coordinator
    //para usar as funções: coordinator.push(.nomeDaTela)
    
    var tripPath = NavigationPath()
    var luggagePath = NavigationPath()
    var searchPath = NavigationPath()
    var sheet: AppRouter?
    
    
    var path: NavigationPath {
        get{
            switch currentTab {
            case .trip:
                return tripPath
            case .luggage:
                return luggagePath
            case .search:
                return searchPath
            }
            
        }
        set{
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
    var currentTab: TabModel = .trip
        
        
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
        guard count > 0 else {return}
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
    
    func presentSheet(_ route: AppRouter) {
        sheet = route
    }
    
    func dismissSheet() {
        sheet = nil
    }
    
    @ViewBuilder
    func build(_ route: AppRouter) -> some View {
        switch route {
        case .tripHome:
            //Chame a tela aqui
            EmptyView()
        case .luggageHome:
            EmptyView()
        }
    }
    
    
    
}
