//
//  TripItemListViewModel.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 07/12/26.
//

import Foundation
import Observation

@Observable
class TripItemListViewModel{
    let delete: any DeleteTripItemBoundary
    let luggage: Luggage?
    
    
    
    init(delete: any DeleteTripItemBoundary, luggage: Luggage?) {
        self.delete = delete
        self.luggage = luggage
    }
}

