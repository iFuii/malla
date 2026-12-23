//
//  CoordinatorTests.swift
//  MallaTests
//
//  Created by Leonardo Gonçalves da Silva on 30/11/26.
//

import Foundation
import SwiftUI
import Testing
@testable import Malla

/// Unit tests for ``Coordinator`` navigation stacks, tab selection, and sheet presentation.
@MainActor
struct CoordinatorTests {
    let coordinator = Coordinator()

    @Test("It should start with empty stacks, trip tab selected, and no sheet")
    func initialState() {
        #expect(coordinator.path.isEmpty)
        #expect(coordinator.currentTab == .trip)
        #expect(coordinator.sheet == nil)
    }

    @Test("It should push a stack route onto the active tab")
    func push() {
        coordinator.push(.createTrip)

        #expect(coordinator.path.count == 1)
        #expect(coordinator.tripPath.count == 1)
        #expect(coordinator.luggagePath.isEmpty)
    }

    @Test("It should pop the last route from the active tab")
    func pop() {
        coordinator.push(.createTrip)
        coordinator.pop()

        #expect(coordinator.path.isEmpty)
    }

    @Test("It should empty the active tab stack on popToRoot")
    func popToRoot() {
        coordinator.push(.createTrip)
        coordinator.push(.tripDetails(UUID()))

        coordinator.popToRoot()
        #expect(coordinator.path.isEmpty)
    }

    @Test("It should remove the requested number of routes on pop(count:)")
    func popCount() {
        let tripID = UUID()
        coordinator.push(.createTrip)
        coordinator.push(.tripDetails(tripID))
        coordinator.push(.editTrip(tripID))

        coordinator.pop(count: 2)
        #expect(coordinator.path.count == 1)
    }

    @Test("It should present and dismiss typed AppSheetRoute modals")
    func presentAndDismissSheet() {
        coordinator.presentSheet(.createBag)
        #expect(coordinator.sheet == .createBag)

        let tripID = UUID()
        coordinator.presentSheet(.createTripLuggage(tripID))
        #expect(coordinator.sheet == .createTripLuggage(tripID))
        #expect(coordinator.sheet?.id == "createTripLuggage-\(tripID.uuidString)")

        coordinator.dismissSheet()
        #expect(coordinator.sheet == nil)
    }

    @Test("Continuing after packing opens the trip list from Trips or Search",
          arguments: [TabModel.trip, .search])
    func returnToTripListAfterPacking(from origin: TabModel) {
        coordinator.currentTab = .luggage
        coordinator.push(.bagDetails(UUID()))
        coordinator.currentTab = .trip
        if origin == .search {
            coordinator.push(.tripDetails(UUID()))
        }
        coordinator.currentTab = origin
        coordinator.push(.tripDetails(UUID()))
        coordinator.push(.packingDone)

        coordinator.returnToTripList()

        #expect(coordinator.currentTab == .trip)
        #expect(coordinator.tripPath.isEmpty)
        #expect(coordinator.searchPath.isEmpty)
        #expect(coordinator.luggagePath.count == 1)
    }

    @Test("It should switch to the trip tab and replace the top route on showTripDetails")
    func showTripDetailsReplacesTopRoute() {
        coordinator.currentTab = .trip
        coordinator.push(.createTrip)

        coordinator.showTripDetails(UUID())

        #expect(coordinator.currentTab == .trip)
        #expect(coordinator.tripPath.count == 1)
    }

    @Test("It should clear sheets, switch to trip tab, and navigate on openTripFromNotification")
    func openTripFromNotificationResetsNavigation() {
        coordinator.currentTab = .search
        coordinator.presentSheet(.createBag)

        coordinator.openTripFromNotification(UUID())

        #expect(coordinator.sheet == nil)
        #expect(coordinator.currentTab == .trip)
        #expect(coordinator.tripPath.count == 1)
    }

    @Test("AppLaunchState should start showing splash and hide it on finishSplash")
    func launchStateFinishesSplash() {
        let launchState = AppLaunchState()
        #expect(launchState.isShowingSplash == true)

        launchState.finishSplash()
        #expect(launchState.isShowingSplash == false)
    }
}
