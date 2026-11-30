//
//  AppRouter.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 26/11/26.
//
//

import Foundation

enum AppRouter: Hashable, Identifiable {

    case tripHome
    case luggageHome

    //  Trips

    case createTrip
    case tripDetails(UUID)

    //  Baggages

    case bagDetails(UUID)

    var id: String {
        String(describing: self)
    }
}


/*
enum AppRouter: Hashable, Identifiable{
    //TODO: Set the correct routes
    case tripHome
    case luggageHome
    
    
    var id: String {
        String(describing: self)
    }
    
    
}
*/
