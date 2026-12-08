//
//  AppViewFactory.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 30/11/26.
//

import SwiftUI

/// Composition Root das telas: é o ÚNICO lugar que conhece Use Cases concretos e monta
/// ViewModels + Views. As Views recebem o ViewModel pronto e nunca criam dependências.
struct AppViewFactory {

    let dependencies: AppDependencies

    // MARK: Use Cases

    private var getTrips: any GetTripInputBoudary { GetTripsUseCase(repository: dependencies.tripRepository) }
    private var deleteTrip: any DeleteTripInputBoudary { DeleteTripUseCase(repository: dependencies.tripRepository) }
    private var updateTrip: any UpdateTripInputBoundary { UpdateTripUseCase(repository: dependencies.tripRepository) }
    private var searchTrips: any SearchTripsInputBoundary { SearchTripsUseCase(repository: dependencies.tripRepository) }
    private var createTrip: any CreateTripInputBoundary {
        CreateTripUseCase(reminderRepository: dependencies.reminderRepository,
                          tripRepository: dependencies.tripRepository)
    }

    private var getLuggage: any GetLuggageInputBoundary { GetLuggageUseCase(luggageRepository: dependencies.luggageRepository) }
    private var deleteLuggage: any DeleteLuggageInputBoundary { DeleteLuggageUseCase(luggageRepository: dependencies.luggageRepository) }
    private var createLuggage: any CreateLuggageInputBoundary { CreateLuggageUseCase(luggageRepository: dependencies.luggageRepository) }
    private var updateLuggage: any UpdateLuggageInputBoundary { UpdateLuggageUseCase(luggageRepository: dependencies.luggageRepository) }
    private var getCities: any GetCitiesInputBoundary { GetCitiesUseCase(service: dependencies.cityService) }

    // MARK: Trip items (checklist)

    private var getTripItems: any GetTripItenBoundary {
        GetTripItenUseCase(tripItemsRepository: dependencies.tripItemsRepository)
    }
    private var createTripItem: any CreateItemInputBoundary {
        CreateItemUseCase(repository: dependencies.tripItemsRepository)
    }
    private var deleteTripItem: any DeleteTripItemBoundary {
        DeleteTripItemUseCase(repository: dependencies.tripItemsRepository)
    }
    private var updateTripItemQuantity: any UpdateTripItemQuantityInputBoundary {
        UpdateTripItemQuantityUseCase(repository: dependencies.tripItemsRepository)
    }
    private var updateTripItemChecked: any UpdateTripItemCheckedInputBoundary {
        UpdateTripItemCheckedUseCase(repository: dependencies.tripItemsRepository)
    }
    private var closeOutboundItems: any CloseOutboundItemsInputBoundary {
        CloseOutboundItemsUseCase(repository: dependencies.tripItemsRepository)
    }

    // MARK: ViewModels

    func makeTripListViewModel() -> TripListViewModel {
        TripListViewModel(getTrips: getTrips, deleteTrip: deleteTrip)
    }

    func makePlanTripViewModel(tripID: UUID?) -> PlanTripViewModel {
        PlanTripViewModel(tripID: tripID, getTrips: getTrips, createTrip: createTrip,
                          updateTrip: updateTrip, getLuggage: getLuggage, getCities: getCities)
    }

    func makeChecklistViewModel(tripID: UUID) -> ChecklistViewModel {
        ChecklistViewModel(
            tripID: tripID,
            getTrips: getTrips,
            updateTrip: updateTrip,
            getLuggage: getLuggage,
            getTripItems: getTripItems,
            createTripItem: createTripItem,
            deleteTripItem: deleteTripItem,
            updateQuantity: updateTripItemQuantity,
            updateChecked: updateTripItemChecked,
        )
    }

    func makeLuggageListViewModel() -> LuggageListViewModel {
        LuggageListViewModel(delete: deleteLuggage, get: getLuggage)
    }

    func makeSaveLuggageViewModel(luggageID: UUID?) -> SaveLuggageViewModel {
        SaveLuggageViewModel(update: updateLuggage, create: createLuggage, existingItem: nil,
                             luggageID: luggageID, get: getLuggage)
    }

    func makeSearchViewModel() -> SearchViewModel {
        SearchViewModel(searchTrips: searchTrips, getLuggage: getLuggage)
    }

    // MARK: Views

    @ViewBuilder
    func makeView(for route: AppRouter) -> some View {

        switch route {

        case .tripHome:
            TripListView(viewModel: makeTripListViewModel())

        case .luggageHome:
            LuggageListView(viewModel: makeLuggageListViewModel())

        case .createTrip:
            PlanTripView(viewModel: makePlanTripViewModel(tripID: nil))

        case .editTrip(let id):
            PlanTripView(viewModel: makePlanTripViewModel(tripID: id))

        case .tripDetails(let id):
            ChecklistView(viewModel: makeChecklistViewModel(tripID: id))

        case .packingDone:
            PackingDoneView()

        case .bagDetails(let id):
            LuggageFormView(viewModel: makeSaveLuggageViewModel(luggageID: id))

        case .createBag:
            LuggageFormView(viewModel: makeSaveLuggageViewModel(luggageID: nil))

        case .search:
            SearchTripsView(viewModel: makeSearchViewModel())
        }
    }
}
