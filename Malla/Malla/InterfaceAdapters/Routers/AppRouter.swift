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

    // [ALTERADO] novas rotas: editar viagem, tela "Boa Viagem!" e busca.
    case createTrip
    case editTrip(UUID)
    case tripDetails(UUID)
    case packingDone
    case search

    //  Baggages

    case bagDetails(UUID)
    // [NOVO] criação de bagagem em sheet (atalho dentro de Planejar Viagem e em Bagagens).
    case createBag

    var id: String {
        String(describing: self)
    }
}
