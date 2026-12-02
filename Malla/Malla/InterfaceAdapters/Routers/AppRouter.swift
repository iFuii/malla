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
