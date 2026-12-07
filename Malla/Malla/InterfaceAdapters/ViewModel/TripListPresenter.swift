//
//  TripListPresenter.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 30/11/26.
//

import Foundation
import Observation

@MainActor
@Observable
final class TripListPresenter {

    private(set) var trips: [Trip] = []
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    private let getTrips: GetTripsUseCase

    init(getTrips: GetTripsUseCase) {
        self.getTrips = getTrips
    }

    func loadTrips() async {
        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {
            trips = try await getTrips.getTrip()
        } catch {
            trips = []
            errorMessage = "Não foi possível carregar as viagens."
        }
    }
}
