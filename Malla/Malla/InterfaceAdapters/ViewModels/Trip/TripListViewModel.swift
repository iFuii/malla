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

    /// Optional trip purpose filter (`nil` includes all trip types).
    var typeFilter: TripType?
    /// `false` displays active trips; `true` displays completed trips.
    var showsDone = false

    private var fullyCheckedTripIDs: Set<UUID> = []
    private let getTrips: any GetTripListInputBoundary
    private let deleteTrip: any DeleteTripInputBoundary

    /// Creates the trip list view model.
    ///
    /// - Parameters:
    ///   - getTrips: Boundary used to fetch persisted trips.
    ///   - deleteTrip: Boundary used to delete a trip.
    init(
        getTrips: any GetTripListInputBoundary,
        deleteTrip: any DeleteTripInputBoundary
    ) {
        self.getTrips = getTrips
        self.deleteTrip = deleteTrip
    }

    /// Trips filtered by the active completion segment (``showsDone``) and ``typeFilter``.
    var filteredTrips: [Trip] {
        trips.filter {
            $0.isReturnCompleted == showsDone && (typeFilter == nil || $0.type == typeFilter)
        }
    }

    /// The checklist can be complete while the trip itself is still active.
    func isChecklistCompleted(for trip: Trip) -> Bool {
        trip.isChecklistManuallyCompleted || fullyCheckedTripIDs.contains(trip.id)
    }

    /// Loads the saved trips and clears the list if the fetch fails.
    func loadTrips() async {
        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {
            let snapshot = try await getTrips.getTripList()
            trips = snapshot.trips
            fullyCheckedTripIDs = snapshot.fullyCheckedTripIDs
        } catch {
            trips = []
            fullyCheckedTripIDs = []
            errorMessage = "Não foi possível carregar as viagens."
        }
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
