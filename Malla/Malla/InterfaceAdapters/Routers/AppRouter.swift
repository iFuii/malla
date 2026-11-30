//
//  AppRouter.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 26/11/26.
//
//
enum AppRouter: Hashable, Identifiable{
    //TODO: Set the correct routes
    case tripHome
    case luggageHome
    
    
    var id: String {
        String(describing: self)
    }
    
    
}
