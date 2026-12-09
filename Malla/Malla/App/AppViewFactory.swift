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

    private var getTrips: any GetTripInputBoundary { GetTripsUseCase(repository: dependencies.tripRepository) }
    private var deleteTrip: any DeleteTripInputBoundary {
        DeleteTripUseCase(repository: dependencies.tripRepository,
                          notificationScheduler: dependencies.notificationScheduler)
    }
    private var updateTrip: any UpdateTripInputBoundary {
        UpdateTripUseCase(repository: dependencies.tripRepository,
                          notificationScheduler: dependencies.notificationScheduler)
    }
    private var searchTrips: any SearchTripsInputBoundary { SearchTripsUseCase(repository: dependencies.tripRepository) }
    private var createTrip: any CreateTripInputBoundary {
        CreateTripUseCase(reminderRepository: dependencies.reminderRepository,
                          tripRepository: dependencies.tripRepository,
                          notificationScheduler: dependencies.notificationScheduler)
    }

    private var getLuggage: any GetLuggageInputBoundary { GetLuggageUseCase(luggageRepository: dependencies.luggageRepository) }
    private var deleteLuggage: any DeleteLuggageInputBoundary { DeleteLuggageUseCase(luggageRepository: dependencies.luggageRepository) }
    private var createLuggage: any CreateLuggageInputBoundary { CreateLuggageUseCase(luggageRepository: dependencies.luggageRepository) }
    private var updateLuggage: any UpdateLuggageInputBoundary { UpdateLuggageUseCase(luggageRepository: dependencies.luggageRepository) }
    private var createTripLuggage: any CreateTripLuggageInputBoundary { CreateTripLuggageUseCase(repository: dependencies.tripLuggageRepository) }
    private var updateTripLuggage: any UpdateTripLuggageInputBoundary { UpdateTripLuggageUseCase(repository: dependencies.tripLuggageRepository) }
    private var deleteTripLuggage: any DeleteTripLuggageInputBoundary { DeleteTripLuggageUseCase(repository: dependencies.tripLuggageRepository) }
    private var getTripLuggage: any GetTripLuggageInputBoundary { GetTripLuggageUseCase(repository: dependencies.tripLuggageRepository) }
    private var getCities: any GetCitiesInputBoundary { GetCitiesUseCase(service: dependencies.cityService) }

    // MARK: Trip items (checklist)

    private var getTripItems: any GetTripItemInputBoundary {
        GetTripItemUseCase(tripItemsRepository: dependencies.tripItemsRepository)
    }
    private var createTripItem: any CreateItemInputBoundary {
        CreateItemUseCase(repository: dependencies.tripItemsRepository)
    }
    private var deleteTripItem: any DeleteTripItemInputBoundary {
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
        PlanTripViewModel(
            tripID: tripID,
            getTrips: getTrips,
            createTrip: createTrip,
            updateTrip: updateTrip,
            getLuggage: getLuggage,
            getCities: getCities,
            createTripItem: createTripItem,
            getTripItems: getTripItems,
            deleteTripItem: deleteTripItem
        )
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
            closeOutboundItems: closeOutboundItems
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

    /// Creates a ``TripLuggageViewModel`` wired with the trip luggage input boundaries.
    ///
    /// - Parameters:
    ///   - luggageID: Optional identifier of an existing trip luggage to load lazily.
    ///   - existingLuggage: Optional preloaded ``TripLuggage`` to edit.
    ///   - trip: Optional trip associated with a newly created trip luggage.
    ///   - tripID: Optional identifier of the trip to load lazily when creating a trip luggage.
    /// - Returns: A configured ``TripLuggageViewModel`` instance.
    func makeTripLuggageViewModel(
        luggageID: UUID? = nil,
        existingLuggage: TripLuggage? = nil,
        trip: TripModel? = nil,
        tripID: UUID? = nil
    ) -> TripLuggageViewModel {
        TripLuggageViewModel(
            create: createTripLuggage,
            update: updateTripLuggage,
            delete: deleteTripLuggage,
            get: getTripLuggage,
            getTrips: getTrips,
            existingLuggage: existingLuggage,
            luggageID: luggageID,
            trip: trip,
            tripID: tripID
        )
    }

    /// Creates a ``TripItemListViewModel`` wired with all trip item input boundaries for a luggage id.
    ///
    /// - Parameter luggageID: Identifier of the luggage whose items are managed.
    /// - Returns: A configured ``TripItemListViewModel`` instance.
    func makeTripItemListViewModel(luggageID: UUID) -> TripItemListViewModel {
        TripItemListViewModel(
            luggageID: luggageID,
            getLuggage: getLuggage,
            get: getTripItems,
            create: createTripItem,
            delete: deleteTripItem,
            updateQuantity: updateTripItemQuantity,
            updateChecked: updateTripItemChecked
        )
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

        case .tripLuggageDetails(let id):
            TripLuggageFormView(viewModel: makeTripLuggageViewModel(luggageID: id))

        case .createTripLuggage(let tripID):
            TripLuggageFormView(viewModel: makeTripLuggageViewModel(tripID: tripID))

        case .tripItems(let luggageID):
            TripItemListView(viewModel: makeTripItemListViewModel(luggageID: luggageID))

        case .search:
            SearchTripsView(viewModel: makeSearchViewModel())
        }
    }
}
