 //
//  CoordinatorProtocol.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 26/11/26.
//
//

import SwiftUI

protocol CoordinatorProtocol{
    associatedtype Destination: View
    
    var path: NavigationPath { get set }
    var sheet: AppRouter? { get set }
    
    func push(_ route: AppRouter)
    func pop()
    func popToRoot()
    func presentSheet(_ route: AppRouter)
    func dismissSheet()
    
    
    
    func build(_ route: AppRouter) -> Destination
}
