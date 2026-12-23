//
//  AppViewFactory.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 30/11/26.
//

import SwiftUI

/// Composition Root for screens: the single place that instantiates concrete use cases and wires
/// view models and views. Views receive configured view models and never instantiate dependencies.
struct AppViewFactory {

    let dependencies: AppDependencies

    // MARK: Stored Use Cases (exposed only as input boundaries)

    private let getTrips: any GetTripInputBoundary
    private let deleteTrip: any DeleteTripInputBoundary
    private let updateTrip: any UpdateTripInputBoundary
    private let searchTrips: any SearchTripsInputBoundary
    private let createTrip: any CreateTripInputBoundary

    private let getLuggage: any GetLuggageInputBoundary
    private let deleteLuggage: any DeleteLuggageInputBoundary
    private let createLuggage: any CreateLuggageInputBoundary
    private let updateLuggage: any UpdateLuggageInputBoundary
    private let createTripLuggage: any CreateTripLuggageInputBoundary
    private let updateTripLuggage: any UpdateTripLuggageInputBoundary
    private let deleteTripLuggage: any DeleteTripLuggageInputBoundary
    private let getTripLuggage: any GetTripLuggageInputBoundary
    private let getCities: any GetCitiesInputBoundary

    private let getTripItems: any GetTripItemInputBoundary
    private let createTripItem: any CreateItemInputBoundary
    private let deleteTripItem: any DeleteTripItemInputBoundary
    private let updateTripItemQuantity: any UpdateTripItemQuantityInputBoundary
    private let updateTripItemChecked: any UpdateTripItemCheckedInputBoundary
    private let closeOutboundItems: any CloseOutboundItemsInputBoundary

    /// Initializes the view factory and builds reusable stateless use case instances.
    ///
    /// - Parameter dependencies: Concrete repositories and platform services for the app.
    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        self.getTrips = GetTripsUseCase(repository: dependencies.tripRepository)
        self.deleteTrip = DeleteTripUseCase(
            repository: dependencies.tripRepository,
            notificationScheduler: dependencies.notificationScheduler
        )
        self.updateTrip = UpdateTripUseCase(
            repository: dependencies.tripRepository,
            notificationScheduler: dependencies.notificationScheduler
        )
        self.searchTrips = SearchTripsUseCase(repository: dependencies.tripRepository)
        self.createTrip = CreateTripUseCase(
            reminderRepository: dependencies.reminderRepository,
            tripRepository: dependencies.tripRepository,
            notificationScheduler: dependencies.notificationScheduler
        )

        self.getLuggage = GetLuggageUseCase(luggageRepository: dependencies.luggageRepository)
        self.deleteLuggage = DeleteLuggageUseCase(luggageRepository: dependencies.luggageRepository)
        self.createLuggage = CreateLuggageUseCase(luggageRepository: dependencies.luggageRepository)
        self.updateLuggage = UpdateLuggageUseCase(luggageRepository: dependencies.luggageRepository)
        self.createTripLuggage = CreateTripLuggageUseCase(repository: dependencies.tripLuggageRepository)
        self.updateTripLuggage = UpdateTripLuggageUseCase(repository: dependencies.tripLuggageRepository)
        self.deleteTripLuggage = DeleteTripLuggageUseCase(repository: dependencies.tripLuggageRepository)
        self.getTripLuggage = GetTripLuggageUseCase(repository: dependencies.tripLuggageRepository)
        self.getCities = GetCitiesUseCase(service: dependencies.cityService)

        self.getTripItems = GetTripItemUseCase(tripItemsRepository: dependencies.tripItemsRepository)
        self.createTripItem = CreateItemUseCase(repository: dependencies.tripItemsRepository)
        self.deleteTripItem = DeleteTripItemUseCase(repository: dependencies.tripItemsRepository)
        self.updateTripItemQuantity = UpdateTripItemQuantityUseCase(repository: dependencies.tripItemsRepository)
        self.updateTripItemChecked = UpdateTripItemCheckedUseCase(repository: dependencies.tripItemsRepository)
        self.closeOutboundItems = CloseOutboundItemsUseCase(repository: dependencies.tripItemsRepository)
    }

    // MARK: ViewModels

    /// Creates a ``TripListViewModel`` configured with trip listing, deletion and item lookups.
    func makeTripListViewModel() -> TripListViewModel {
        TripListViewModel(
            getTrips: getTrips,
            deleteTrip: deleteTrip,
            items: dependencies.tripItemsRepository
        )
    }

    /// Creates a ``PlanTripViewModel`` for creating a new trip or editing `tripID`.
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

    /// Creates a ``ChecklistViewModel`` for the trip identified by `tripID`.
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

    /// Creates a ``LuggageListViewModel`` wired with luggage listing and deletion boundaries.
    func makeLuggageListViewModel() -> LuggageListViewModel {
        LuggageListViewModel(delete: deleteLuggage, get: getLuggage)
    }

    /// Creates a ``SaveLuggageViewModel`` for creating a luggage or editing `luggageID`.
    func makeSaveLuggageViewModel(luggageID: UUID?) -> SaveLuggageViewModel {
        SaveLuggageViewModel(update: updateLuggage, create: createLuggage, existingItem: nil,
                             luggageID: luggageID, get: getLuggage)
    }

    /// Creates a ``SearchViewModel`` configured with trip search and luggage lookup boundaries.
    func makeSearchViewModel() -> SearchViewModel {
        SearchViewModel(searchTrips: searchTrips, getLuggage: getLuggage)
    }

    /// Creates a ``TripLuggageViewModel`` wired with the trip luggage input boundaries.
    ///
    /// - Parameters:
    ///   - luggageID: Optional identifier of an existing trip luggage to load lazily.
    ///   - existingLuggage: Optional preloaded ``TripLuggage`` to edit.
    ///   - tripID: Optional identifier of the trip associated with a newly created trip luggage.
    /// - Returns: A configured ``TripLuggageViewModel`` instance.
    func makeTripLuggageViewModel(
        luggageID: UUID? = nil,
        existingLuggage: TripLuggage? = nil,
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

    /// Builds the root view for a given top-level ``TabModel``.
    ///
    /// - Parameter tab: The tab whose root screen should be constructed.
    @ViewBuilder
    func makeRootView(for tab: TabModel) -> some View {
        switch tab {
        case .trip:
            TripListView(viewModel: makeTripListViewModel())
        case .luggage:
            LuggageListView(viewModel: makeLuggageListViewModel())
        case .search:
            SearchTripsView(viewModel: makeSearchViewModel())
        }
    }

    /// Builds the pushed destination view for a given ``AppRoute``.
    ///
    /// - Parameter route: The stack destination to construct.
    @ViewBuilder
    func makeView(for route: AppRoute) -> some View {
        switch route {
        case .createTrip:
            PlanTripView(viewModel: makePlanTripViewModel(tripID: nil))
        case .editTrip(let id):
            PlanTripView(viewModel: makePlanTripViewModel(tripID: id))
        case .tripDetails(let id):
            TripDetailView(checklistViewModel: makeChecklistViewModel(tripID: id))
        case .packingDone:
            PackingDoneView()
        case .bagDetails(let id):
            LuggageFormView(viewModel: makeSaveLuggageViewModel(luggageID: id))
        case .tripLuggageDetails(let id):
            TripLuggageFormView(viewModel: makeTripLuggageViewModel(luggageID: id))
        case .tripItems(let luggageID):
            TripItemListView(viewModel: makeTripItemListViewModel(luggageID: luggageID))
        }
    }

    /// Builds the modal sheet view for a given ``AppSheetRoute``.
    ///
    /// - Parameter route: The modal sheet route to construct.
    @ViewBuilder
    func makeSheetView(for route: AppSheetRoute) -> some View {
        switch route {
        case .createBag:
            LuggageFormView(viewModel: makeSaveLuggageViewModel(luggageID: nil))
        case .createTripLuggage(let tripID):
            TripLuggageFormView(viewModel: makeTripLuggageViewModel(tripID: tripID))
        }
    }
}
