//
//  TripListViewModel.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 30/11/26.
//  (antes: TripListPresenter.swift)
//

import Foundation
import Observation

/// View model for the Trips tab: loading, status/purpose filtering, and trip deletion.
@MainActor
@Observable
final class TripListViewModel {

    private(set) var trips: [Trip] = []
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    /// Identifiers of the trips whose outbound list was already closed.
    ///
    /// Read once per ``loadTrips()`` and cached here, so the view resolves the leg with a simple
    /// set lookup instead of querying the store for every card.
    private(set) var returnLegIDs: Set<UUID> = []

    /// Optional trip purpose filter (`nil` includes all trip types).
    var typeFilter: TripType?
    /// `false` displays active trips; `true` displays completed trips.
    var showsDone = false

    private let getTrips: any GetTripInputBoundary
    private let deleteTrip: any DeleteTripInputBoundary
    private let items: any TripItemsRepository

    /// Creates the trip list view model.
    ///
    /// - Parameters:
    ///   - getTrips: Boundary used to fetch persisted trips.
    ///   - deleteTrip: Boundary used to delete a trip.
    ///   - items: Repository used to tell which trips already have return items.
    init(
        getTrips: any GetTripInputBoundary,
        deleteTrip: any DeleteTripInputBoundary,
        items: any TripItemsRepository
    ) {
        self.getTrips = getTrips
        self.deleteTrip = deleteTrip
        self.items = items
    }

    /// Trips filtered by the active completion segment (``showsDone``) and ``typeFilter``.
    var filteredTrips: [Trip] {
        trips.filter {
            $0.isReturnCompleted == showsDone && (typeFilter == nil || $0.type == typeFilter)
        }
    }

    /// Loads all persisted trips and updates ``trips``, ``returnLegIDs`` and ``errorMessage``.
    func loadTrips() async {
        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {
            trips = try await getTrips.getTrip()   // [CORREÇÃO] era `execute()`
            await loadReturnLegIDs()
        } catch {
            trips = []
            returnLegIDs = []
            errorMessage = "Não foi possível carregar as viagens."
        }
    }

    /// Fills ``returnLegIDs`` with the trips that already have return items.
    ///
    /// A failed read leaves the set empty, so the cards fall back to "Ida" instead of breaking
    /// the whole list.
    private func loadReturnLegIDs() async {
        var returning: Set<UUID> = []
        for trip in trips where !trip.luggageIDs.isEmpty {
            let legItems = (try? await items.getItems(
                luggages: trip.luggageIDs,
                tripID: trip.id,
                isReturn: true
            )) ?? []
            if !legItems.isEmpty { returning.insert(trip.id) }
        }
        returnLegIDs = returning
    }

    /// Deletes `trip` via ``DeleteTripInputBoundary`` and refreshes ``trips``.
    ///
    /// - Parameter trip: The trip selected for deletion.
    func delete(_ trip: Trip) async {
        do {
            try await deleteTrip.deleteTrip(tripID: trip.id)
            await loadTrips()
        } catch {
            errorMessage = "Não foi possível excluir a viagem."
        }
    }
}
