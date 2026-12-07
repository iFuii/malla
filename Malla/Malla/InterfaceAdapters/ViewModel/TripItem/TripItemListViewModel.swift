//
//  TripItemListViewModel.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 07/12/26.
//

import Foundation

@Observable
class TripItemListViewModel{
    let delete: DeleteTripItemUseCase
    let luggage: Luggage?
    
    
    
    init(delete: DeleteTripItemUseCase, luggage: Luggage?) {
        self.delete = delete
        self.luggage = luggage
    }
}

