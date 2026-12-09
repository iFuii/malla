//
//  TripListViewModel.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 30/11/26.
//  (antes: TripListPresenter.swift)
//

import Foundation
import Observation

/// ViewModel da tela "Minhas Viagens".
///
/// [ALTERADO] Antes `TripListPresenter`. Mudanças:
/// - CORREÇÃO DO ERRO DE COMPILAÇÃO `Value of type 'GetTripsUseCase' has no member 'execute'`:
///   o Júlio renomeou o método do caso de uso para `getTrip()` (protocolo `GetTripInputBoundary`)
///   e este arquivo ainda chamava `execute()`.
/// - Passou a depender dos PROTOCOLOS (`GetTripInputBoundary`, `DeleteTripInputBoundary`) e não das
///   structs concretas — é o que a Clean Architecture pede (a regra de dependência aponta para
///   as portas de entrada dos Use Cases) e permite testar o ViewModel com dublês.
/// - Renomeado para `ViewModel` para ficar igual aos do Leonardo (`LuggageListViewModel`...).
/// - Recebeu o estado de filtro (`typeFilter`, `showsDone`) e `filteredTrips`: o que antes era
///   `@State` + `filter` dentro da View agora é lógica de apresentação testável aqui.
/// - Recebeu `delete(_:)` (swipe/menu de contexto da lista).
@MainActor
@Observable
final class TripListViewModel {

    private(set) var trips: [Trip] = []
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    /// Filtro por motivo (nil = todas). Estado de apresentação.
    var typeFilter: TripType?
    /// `false` = viagens em andamento; `true` = concluídas (aba do `StatusSegmentedControl`).
    var showsDone = false

    private let getTrips: any GetTripInputBoundary
    private let deleteTrip: any DeleteTripInputBoundary

    init(getTrips: any GetTripInputBoundary, deleteTrip: any DeleteTripInputBoundary) {
        self.getTrips = getTrips
        self.deleteTrip = deleteTrip
    }

    /// Viagens exibidas considerando aba (andamento/concluídas) e filtro por motivo.
    var filteredTrips: [Trip] {
        trips.filter {
            $0.isReturnCompleted == showsDone && (typeFilter == nil || $0.type == typeFilter)
        }
    }

    func loadTrips() async {
        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {
            trips = try await getTrips.getTrip()   // [CORREÇÃO] era `execute()`
        } catch {
            trips = []
            errorMessage = "Não foi possível carregar as viagens."
        }
    }

    func delete(_ trip: Trip) async {
        do {
            try await deleteTrip.deleteTrip(tripID: trip.id)
            await loadTrips()
        } catch {
            errorMessage = "Não foi possível excluir a viagem."
        }
    }
}
