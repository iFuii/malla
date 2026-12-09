//
//  ChecklistViewModelTests.swift
//  MallaTests
//

import Foundation
import Testing
@testable import Malla

@MainActor
struct ChecklistViewModelTests {

    private struct SUT {
        let viewModel: ChecklistViewModel
        let update: SpyUpdateTripUseCase
        let luggage: SpyGetLuggageUseCase
        let first: Luggage
        let second: Luggage
        let passport: ChecklistItem
        let sunscreen: ChecklistItem
    }

    /// A trip with two bags: an essential item in the first, a regular item in the second.
    private func makeLoadedSUT() async -> SUT {
        let first = Fixture.luggage(name: "First")
        let second = Fixture.luggage(name: "Second")
        let passport = ChecklistItem(name: "Passport", isEssential: true, luggageID: first.id)
        let sunscreen = ChecklistItem(name: "Sunscreen", luggageID: second.id)
        let trip = Fixture.trip(luggageIDs: [first.id, second.id], items: [passport, sunscreen])

        let update = SpyUpdateTripUseCase()
        let luggage = SpyGetLuggageUseCase(luggage: [first, second])
        let viewModel = ChecklistViewModel(tripID: trip.id,
                                           getTrips: SpyGetTripUseCase(trips: [trip]),
                                           updateTrip: update,
                                           getLuggage: luggage)
        await viewModel.load()

        return SUT(viewModel: viewModel, update: update, luggage: luggage,
                   first: first, second: second, passport: passport, sunscreen: sunscreen)
    }

    // MARK: Loading

    @Test("It should load the trip and select its first bag")
    func load() async {
        let sut = await makeLoadedSUT()

        #expect(sut.viewModel.state == .ready)
        #expect(sut.viewModel.selectedLuggageID == sut.first.id)
        #expect(sut.viewModel.bags.map(\.id) == [sut.first.id, sut.second.id])
        #expect(sut.viewModel.items == [sut.passport])
        #expect(sut.viewModel.items(essential: true) == [sut.passport])
        #expect(sut.viewModel.items(essential: false).isEmpty)
    }

    @Test("It should be not found when the trip does not exist")
    func loadNotFound() async {
        let viewModel = ChecklistViewModel(tripID: UUID(),
                                           getTrips: SpyGetTripUseCase(),
                                           updateTrip: SpyUpdateTripUseCase(),
                                           getLuggage: SpyGetLuggageUseCase())

        await viewModel.load()

        #expect(viewModel.state == .notFound)
        #expect(viewModel.trip == nil)
    }

    @Test("It should keep the trip bags when reloading the luggage fails")
    func loadLuggageFailureKeepsBags() async {
        let sut = await makeLoadedSUT()
        sut.luggage.error = SpyError.failed

        await sut.viewModel.loadLuggage()

        #expect(sut.viewModel.trip?.luggageIDs == [sut.first.id, sut.second.id])
        #expect(sut.viewModel.bags.count == 2)
        #expect(sut.viewModel.errorMessage == "Não foi possível carregar as bagagens.")
    }

    @Test("It should drop from the trip a bag that no longer exists")
    func loadLuggageDropsMissingBag() async {
        let sut = await makeLoadedSUT()
        sut.luggage.luggage = [sut.second]

        await sut.viewModel.loadLuggage()

        #expect(sut.viewModel.trip?.luggageIDs == [sut.second.id])
        #expect(sut.viewModel.selectedLuggageID == sut.second.id)
    }

    // MARK: Items

    @Test("It should toggle an item, update the progress and save")
    func toggle() async {
        let sut = await makeLoadedSUT()

        await sut.viewModel.toggle(sut.passport)

        #expect(sut.viewModel.progress == 0.5)
        #expect(sut.viewModel.allChecked == false)
        #expect(sut.update.updatedTrips.last?.items.first?.isChecked == true)
    }

    @Test("It should add a trimmed item to the selected bag and ignore blank names")
    func addItem() async {
        let sut = await makeLoadedSUT()

        await sut.viewModel.addItem(name: "   ", essential: false)
        #expect(sut.update.updatedTrips.isEmpty)

        await sut.viewModel.addItem(name: "  Charger ", essential: false)

        let added = sut.viewModel.items(essential: false).first
        #expect(added?.name == "Charger")
        #expect(added?.luggageID == sut.first.id)
        #expect(sut.update.updatedTrips.count == 1)
    }

    @Test("It should remove an item")
    func removeItem() async {
        let sut = await makeLoadedSUT()

        await sut.viewModel.remove(sut.passport.id)

        #expect(sut.viewModel.activeItems == [sut.sunscreen])
    }

    @Test("It should never set a quantity below one", arguments: [(5, 5), (0, 1), (-3, 1)])
    func setQuantity(input: Int, expected: Int) async {
        let sut = await makeLoadedSUT()

        await sut.viewModel.setQuantity(sut.passport.id, input)

        #expect(sut.viewModel.items.first?.quantity == expected)
    }

    // MARK: Bags

    @Test("It should remove the selected bag with its items, but never the last bag")
    func removeSelectedBag() async {
        let sut = await makeLoadedSUT()
        #expect(sut.viewModel.canRemoveBag)

        await sut.viewModel.removeSelectedBag()

        #expect(sut.viewModel.trip?.luggageIDs == [sut.second.id])
        #expect(sut.viewModel.activeItems == [sut.sunscreen])
        #expect(sut.viewModel.canRemoveBag == false)

        await sut.viewModel.removeSelectedBag()
        #expect(sut.viewModel.trip?.luggageIDs == [sut.second.id])
    }

    @Test("It should add only known bags that are not in the trip yet")
    func addBags() async {
        let sut = await makeLoadedSUT()
        let extra = Fixture.luggage(name: "Extra")
        sut.luggage.luggage.append(extra)
        await sut.viewModel.loadLuggage()
        #expect(sut.viewModel.bagsAvailableToAdd.map(\.id) == [extra.id])

        await sut.viewModel.addBags([sut.first.id, UUID(), extra.id])

        #expect(sut.viewModel.trip?.luggageIDs == [sut.first.id, sut.second.id, extra.id])
    }

    // MARK: Outbound and return

    @Test("It should create an unchecked return list when closing the outbound list")
    func closeOutbound() async {
        let sut = await makeLoadedSUT()
        await sut.viewModel.toggle(sut.passport)

        let saved = await sut.viewModel.closeOutbound()

        #expect(saved)
        #expect(sut.viewModel.isReturnLeg)
        #expect(sut.viewModel.activeItems.count == 2)
        #expect(sut.viewModel.activeItems.allSatisfy { !$0.isChecked })
    }

    @Test("It should complete the trip when finishing the return")
    func finishReturn() async {
        let sut = await makeLoadedSUT()

        let saved = await sut.viewModel.finishReturn()

        #expect(saved)
        #expect(sut.viewModel.isReturnCompleted)
    }

    @Test("It should restore the trip and report the failure when saving fails")
    func saveFailureRollsBack() async {
        let sut = await makeLoadedSUT()
        let before = sut.viewModel.trip
        sut.update.error = SpyError.failed

        let saved = await sut.viewModel.closeOutbound()

        #expect(saved == false)
        #expect(sut.viewModel.trip == before)
        #expect(sut.viewModel.errorMessage == "Não foi possível salvar as alterações do checklist.")
    }
}
