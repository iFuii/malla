//
//  PlanTripViewModelFlowTests.swift
//  MallaTests
//
//  Covers what PlanTripViewModelTests (reminders) does not: loading, validation,
//  checklist generation, saving errors, luggage estimate and cities.
//

import Foundation
import SwiftData
import Testing
@testable import Malla

/// Unit tests for ``PlanTripViewModel`` trip loading, validation, checklist generation, and saving.
@MainActor
struct PlanTripViewModelFlowTests {

    private struct SUT {
        let viewModel: PlanTripViewModel
        let create: SpyCreateTripUseCase
        let update: SpyUpdateTripUseCase
        let cities: SpyGetCitiesUseCase
        let createTripItem: SpyCreateTripItemUseCase
    }

    private func makeSUT(tripID: UUID? = nil, trips: [Trip] = [], luggage: [Luggage] = []) -> SUT {
        let create = SpyCreateTripUseCase()
        let update = SpyUpdateTripUseCase()
        let cities = SpyGetCitiesUseCase(cities: [Municipality(id: 1, name: "São Paulo"),
                                                  Municipality(id: 2, name: "Santos")])
        let createTripItem = SpyCreateTripItemUseCase()
        let viewModel = PlanTripViewModel(tripID: tripID,
                                          getTrips: SpyGetTripUseCase(trips: trips),
                                          createTrip: create,
                                          updateTrip: update,
                                          getLuggage: SpyGetLuggageUseCase(luggage: luggage),
                                          getCities: cities,
                                          createTripItem: createTripItem)
        return SUT(viewModel: viewModel, create: create, update: update, cities: cities, createTripItem: createTripItem)
    }

    private func fillForm(_ viewModel: PlanTripViewModel) async {
        await viewModel.load()
        viewModel.originUF = .sp
        viewModel.origin = "São Paulo"
        viewModel.destinationUF = .rj
        viewModel.destination = "  Rio de Janeiro  "
        let start = Calendar.current.startOfDay(for: .now).addingTimeInterval(5 * 86_400)
        viewModel.startDate = start
        viewModel.endDate = Calendar.current.date(byAdding: .day, value: 1, to: start)
        viewModel.type = .freeTime
    }

    @Test("It should start ready and invalid when creating a trip")
    func initialState() {
        let sut = makeSUT()

        #expect(sut.viewModel.state == .ready)
        #expect(sut.viewModel.isEditing == false)
        #expect(sut.viewModel.isValid == false)
        #expect(sut.viewModel.duration == 1)
        #expect(sut.viewModel.assessment == nil)
    }

    @Test("It should be not found when editing a trip that does not exist")
    func loadNotFound() async {
        let sut = makeSUT(tripID: UUID())
        #expect(sut.viewModel.state == .loading)

        await sut.viewModel.load()

        #expect(sut.viewModel.state == .notFound)
    }

    @Test("It should fill the form when editing a trip")
    func loadExisting() async {
        let bag = Fixture.luggage()
        let trip = Fixture.trip(luggageIDs: [bag.id])
        let sut = makeSUT(tripID: trip.id, trips: [trip], luggage: [bag])

        await sut.viewModel.load()

        #expect(sut.viewModel.state == .ready)
        #expect(sut.viewModel.destination == trip.destination)
        #expect(sut.viewModel.originUF == .sp)
        #expect(sut.viewModel.duration == trip.duration)
        #expect(sut.viewModel.selectedLuggageIDs == [bag.id])
        #expect(sut.viewModel.isValid)
    }

    @Test("It should create a trip with a generated checklist")
    func createTrip() async throws {
        let bag = Fixture.luggage()
        let sut = makeSUT(luggage: [bag])
        await fillForm(sut.viewModel)
        sut.viewModel.repeatChoice = .daily

        let trip = try #require(await sut.viewModel.generateList())

        #expect(sut.create.createdTrips == [trip])
        #expect(sut.update.updatedTrips.isEmpty)
        #expect(trip.destination == "Rio de Janeiro")
        #expect(trip.duration == 2)
        #expect(trip.recurrence == .daily)
        #expect(trip.luggageIDs == [bag.id])
        #expect(sut.createTripItem.requests.contains { $0.name == "Protetor solar" && $0.luggageID == bag.id })
    }

    @Test("It should not save an invalid form")
    func invalidForm() async {
        let sut = makeSUT()
        await fillForm(sut.viewModel) // no luggage available

        let trip = await sut.viewModel.generateList()

        #expect(trip == nil)
        #expect(sut.create.createdTrips.isEmpty)
    }

    @Test("It should show the domain error message when saving fails")
    func domainError() async {
        let sut = makeSUT(luggage: [Fixture.luggage()])
        await fillForm(sut.viewModel)
        sut.create.error = TripError.dateNotAllowed

        let trip = await sut.viewModel.generateList()

        #expect(trip == nil)
        #expect(sut.viewModel.errorMessage == TripError.dateNotAllowed.errorDescription)
    }

    @Test("It should show a generic message for an unknown error")
    func unknownError() async {
        let sut = makeSUT(luggage: [Fixture.luggage()])
        await fillForm(sut.viewModel)
        sut.create.error = SpyError.failed

        _ = await sut.viewModel.generateList()

        #expect(sut.viewModel.errorMessage == "Não foi possível salvar a viagem. Tente novamente.")
    }

    @Test("It should update the trip when editing without creating a duplicate")
    func editUpdatesExistingTrip() async throws {
        let bag = Fixture.luggage()
        let existing = Fixture.trip(luggageIDs: [bag.id])
        let sut = makeSUT(tripID: existing.id, trips: [existing], luggage: [bag])
        await sut.viewModel.load()

        let trip = try #require(await sut.viewModel.generateList())

        #expect(trip.id == existing.id)
        #expect(sut.update.updatedTrips.count == 1)
        #expect(sut.create.createdTrips.isEmpty)
    }

    @Test("It should persist the updated trip type when editing")
    func editPersistsUpdatedReason() async throws {
        let bag = Fixture.luggage()
        let existing = Fixture.trip(luggageIDs: [bag.id])
        let sut = makeSUT(tripID: existing.id, trips: [existing], luggage: [bag])
        await sut.viewModel.load()
        sut.viewModel.type = .work

        let trip = try #require(await sut.viewModel.generateList())

        #expect(trip.type == .work)
        #expect(sut.update.updatedTrips.first?.type == .work)
    }

    @Test("It should flag luggage that is too small", arguments: [(LitersModel.s, true), (LitersModel.xl, false)])
    func assessment(liters: LitersModel, isInsufficient: Bool) async {
        let sut = makeSUT(luggage: [Fixture.luggage(liters: liters)])

        await fillForm(sut.viewModel)

        #expect(sut.viewModel.assessment?.isInsufficient == isInsufficient)
    }

    @Test("It should ignore unknown luggage identifiers")
    func unknownLuggage() async {
        let bag = Fixture.luggage()
        let sut = makeSUT(luggage: [bag])
        await sut.viewModel.load()

        sut.viewModel.setSelectedLuggageIDs([UUID(), bag.id])

        #expect(sut.viewModel.selectedLuggageIDs == [bag.id])
    }

    @Test("It should clear the typed city and load the cities when the origin state changes")
    func originState() async {
        let sut = makeSUT()
        sut.viewModel.origin = "Old city"

        await sut.viewModel.updateOriginUF(.sp)

        #expect(sut.viewModel.origin.isEmpty)
        #expect(sut.cities.requestedUFs == [.sp])
        #expect(sut.viewModel.originCities.count == 2)
        #expect(sut.viewModel.filteredOriginCities(query: "sao").map(\.id) == [1])
    }

    @Test("It should expose a message when the destination cities cannot be loaded")
    func citiesFailure() async {
        let sut = makeSUT()
        sut.cities.error = SpyError.failed

        await sut.viewModel.updateDestinationUF(.rj)

        #expect(sut.viewModel.destinationCities.isEmpty)
        #expect(sut.viewModel.isLoadingDestinationCities == false)
        #expect(sut.viewModel.destinationCitiesError != nil)
    }

    @Test("It should generate all default essential items with day-based quantities for a 1-day same-day trip")
    func sameDayTripCalculatesOneDayQuantities() async throws {
        let bag = Fixture.luggage()
        let sut = makeSUT(luggage: [bag])
        await fillForm(sut.viewModel)

        let calendar = Calendar.current
        let baseDay = calendar.startOfDay(for: .now).addingTimeInterval(3 * 86_400)
        sut.viewModel.startDate = calendar.date(byAdding: .hour, value: 8, to: baseDay)
        sut.viewModel.endDate = calendar.date(byAdding: .hour, value: 21, to: baseDay)
        sut.viewModel.type = .work

        let trip = try #require(await sut.viewModel.generateList())

        #expect(trip.duration == 1)
        let requests = sut.createTripItem.requests
        let essentials = requests.filter(\.isEssencial)
        #expect(essentials.count == 8)
        #expect(requests.first(where: { $0.name == "Camisetas" })?.quantity == 1)
        #expect(requests.first(where: { $0.name == "Roupas íntimas" })?.quantity == 2)
        #expect(requests.contains { $0.name == "Documento" && $0.isEssencial && !$0.isCustom })
        #expect(requests.contains { $0.name == "Notebook" && !$0.isEssencial && !$0.isCustom })
        #expect(requests.allSatisfy { $0.size != nil && ($0.size ?? 0) > 0 })
    }

    @Test("It should calculate duration by calendar days even across midnight")
    func crossMidnightDurationCalculation() async throws {
        let bag = Fixture.luggage()
        let sut = makeSUT(luggage: [bag])
        await fillForm(sut.viewModel)

        let calendar = Calendar.current
        let day1 = calendar.startOfDay(for: .now).addingTimeInterval(4 * 86_400)
        sut.viewModel.startDate = calendar.date(byAdding: .hour, value: 23, to: day1)
        sut.viewModel.endDate = calendar.date(byAdding: .hour, value: 31, to: day1) // next day 07:00

        let trip = try #require(await sut.viewModel.generateList())

        #expect(trip.duration == 2)
        #expect(sut.createTripItem.requests.first(where: { $0.name == "Camisetas" })?.quantity == 2)
        #expect(sut.createTripItem.requests.first(where: { $0.name == "Roupas íntimas" })?.quantity == 3)
    }

    @Test("It should surface an error and return nil when default item persistence fails")
    func defaultItemCreationFailureIsNotSwallowed() async {
        let bag = Fixture.luggage()
        let sut = makeSUT(luggage: [bag])
        await fillForm(sut.viewModel)
        sut.createTripItem.error = ItemsUseCaseError.notFound

        let trip = await sut.viewModel.generateList()

        #expect(trip == nil)
        #expect(sut.viewModel.errorMessage == "Não foi possível gerar os itens da lista. Tente novamente.")
    }

    @Test("It should regenerate default items on edit while preserving user-added custom items")
    func editTripRegeneratesDefaultItemsAndKeepsCustomItems() async throws {
        let bag = Fixture.luggage()
        let existing = Fixture.trip(duration: 2, luggageIDs: [bag.id])
        let oldShirt = Items(name: "Camisetas", quantity: 2, size: 1.5, isEssencial: true, isCustom: false, luggageID: bag.id)
        let customItem = Items(name: "Remédio", quantity: 1, size: nil, isEssencial: true, isCustom: true, luggageID: bag.id)

        let create = SpyCreateTripUseCase()
        let update = SpyUpdateTripUseCase()
        let createTripItem = SpyCreateTripItemUseCase()
        let getTripItems = SpyGetTripItemsUseCase(items: [oldShirt, customItem])
        let deleteTripItem = SpyDeleteTripItemUseCase()

        let viewModel = PlanTripViewModel(
            tripID: existing.id,
            getTrips: SpyGetTripUseCase(trips: [existing]),
            createTrip: create,
            updateTrip: update,
            getLuggage: SpyGetLuggageUseCase(luggage: [bag]),
            getCities: SpyGetCitiesUseCase(),
            createTripItem: createTripItem,
            getTripItems: getTripItems,
            deleteTripItem: deleteTripItem
        )

        await viewModel.load()
        viewModel.endDate = Calendar.current.date(byAdding: .day, value: 4, to: existing.date) // 5 days

        let updated = try #require(await viewModel.generateList())

        #expect(updated.duration == 5)
        #expect(deleteTripItem.calls.count == 1)
        #expect(deleteTripItem.calls.first?.itemIDs == [oldShirt.id])
        #expect(createTripItem.requests.first(where: { $0.name == "Camisetas" })?.quantity == 5)
        #expect(createTripItem.requests.first(where: { $0.name == "Roupas íntimas" })?.quantity == 6)
    }

    @Test("End-to-end SwiftData flow generates default items, allows adding essential and non-essential items, and updates progress")
    func endToEndSwiftDataTripAndChecklistFlow() async throws {
        let schema = Schema([
            TripModel.self,
            TripItemModel.self,
            TripLuggageModel.self,
            LuggageModel.self,
            ReminderModel.self
        ])
        let container = try ModelContainer(
            for: schema,
            configurations: [
                ModelConfiguration(
                    "PlanTripViewModelFlowTests-\(UUID().uuidString)",
                    schema: schema,
                    isStoredInMemoryOnly: true
                )
            ]
        )

        let luggageRepo = SwiftDataLuggageRepository(modelContainer: container)
        let tripRepo = SwiftDataTripRepository(modelContainer: container)
        let reminderRepo = SwiftDataReminderRepository(modelContainer: container)
        let tripItemsRepo = SwiftDataTripItemsRepository(modelContainer: container)

        // 1. Register a real LuggageModel (as created in the Luggages tab)
        let registeredBag = Luggage(id: UUID(), name: "Mala M", liters: .m, occupation: 0, type: .rodinhas)
        try await luggageRepo.add(registeredBag)

        let createItemUseCase = CreateItemUseCase(repository: tripItemsRepo)
        let getTripItemsUseCase = GetTripItemUseCase(tripItemsRepository: tripItemsRepo)
        let deleteTripItemUseCase = DeleteTripItemUseCase(repository: tripItemsRepo)
        let updateQuantityUseCase = UpdateTripItemQuantityUseCase(repository: tripItemsRepo)
        let updateCheckedUseCase = UpdateTripItemCheckedUseCase(repository: tripItemsRepo)
        let closeOutboundUseCase = CloseOutboundItemsUseCase(repository: tripItemsRepo)
        let getTripsUseCase = GetTripsUseCase(repository: tripRepo)
        let createTripUseCase = CreateTripUseCase(
            reminderRepository: reminderRepo,
            tripRepository: tripRepo,
            notificationScheduler: MockNotificationScheduler()
        )
        let updateTripUseCase = UpdateTripUseCase(
            repository: tripRepo,
            notificationScheduler: MockNotificationScheduler()
        )
        let getLuggageUseCase = GetLuggageUseCase(luggageRepository: luggageRepo)

        // 2. Create a 4-day trip via PlanTripViewModel
        let planVM = PlanTripViewModel(
            tripID: nil,
            getTrips: getTripsUseCase,
            createTrip: createTripUseCase,
            updateTrip: updateTripUseCase,
            getLuggage: getLuggageUseCase,
            getCities: SpyGetCitiesUseCase(),
            createTripItem: createItemUseCase,
            getTripItems: getTripItemsUseCase,
            deleteTripItem: deleteTripItemUseCase
        )
        await planVM.load()
        planVM.originUF = .sp
        planVM.origin = "São Paulo"
        planVM.destinationUF = .rj
        planVM.destination = "Rio de Janeiro"
        let start = Calendar.current.startOfDay(for: .now).addingTimeInterval(5 * 86_400)
        planVM.startDate = start
        planVM.endDate = Calendar.current.date(byAdding: .day, value: 3, to: start) // 4 inclusive days
        planVM.type = .freeTime
        planVM.setSelectedLuggageIDs([registeredBag.id])

        let savedTrip = try #require(await planVM.generateList())
        #expect(savedTrip.duration == 4)

        // 3. Load ChecklistViewModel and verify default essential + extra items persisted in SwiftData
        let checklistVM = ChecklistViewModel(
            tripID: savedTrip.id,
            getTrips: getTripsUseCase,
            updateTrip: updateTripUseCase,
            getLuggage: getLuggageUseCase,
            getTripItems: getTripItemsUseCase,
            createTripItem: createItemUseCase,
            deleteTripItem: deleteTripItemUseCase,
            updateQuantity: updateQuantityUseCase,
            updateChecked: updateCheckedUseCase,
            closeOutboundItems: closeOutboundUseCase
        )
        await checklistVM.load()

        #expect(checklistVM.items(essential: true).count == 8)
        #expect(checklistVM.items(essential: false).count == 2)
        let shirts = try #require(checklistVM.items(essential: true).first(where: { $0.name == "Camisetas" }))
        let underwear = try #require(checklistVM.items(essential: true).first(where: { $0.name == "Roupas íntimas" }))
        #expect(shirts.quantity == 4)
        #expect(underwear.quantity == 5)

        // 4. Add both an essential custom item and a non-essential custom item via ChecklistViewModel
        let addedEssential = await checklistVM.addItem(name: "Remédio", essential: true)
        let addedNonEssential = await checklistVM.addItem(name: "Guarda-chuva", essential: false)
        #expect(addedEssential)
        #expect(addedNonEssential)
        #expect(checklistVM.errorMessage == nil)
        #expect(checklistVM.items(essential: true).contains(where: { $0.name == "Remédio" && $0.isCustom }))
        #expect(checklistVM.items(essential: false).contains(where: { $0.name == "Guarda-chuva" && $0.isCustom }))

        // 5. Check generated items and custom item; verify progress bar reflects day-based quantities
        let customUmbrella = try #require(checklistVM.items(essential: false).first(where: { $0.name == "Guarda-chuva" }))
        await checklistVM.toggle(shirts)          // 4 * 1.5L = 6.0L
        await checklistVM.toggle(underwear)       // 5 * 0.5L = 2.5L
        await checklistVM.toggle(customUmbrella)  // custom -> 0L

        let expectedProgress = (6.0 + 2.5) / LitersModel.m.capacityLiters
        #expect(abs(checklistVM.progress - expectedProgress) < 0.0001)
    }
}
