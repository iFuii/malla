//
//  CoordinatorTests.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 30/11/26.
//
import Testing
import SwiftUI
@testable import Malla

@MainActor
struct CoordinatorTests {
    let coordinator = Coordinator()
    
    @Test("It should start with an empty stack and on the main screen")
    func initialState() {
       
        
        #expect(coordinator.path.isEmpty)
        #expect(coordinator.currentTab == .trip)
        #expect(coordinator.sheet == nil)
    }
    
    @Test("You should be able to add a new element")
    func push() {
        
        coordinator.push(.tripHome)
        
        #expect(coordinator.path.count == 1)
    }
    
    @Test("You should be able to remove the last element")
    func pop() {
        coordinator.push(.tripHome)
        coordinator.pop()
        
        #expect(coordinator.path.isEmpty)
        
    }
    
    @Test("You should be able to empty the stack")
    func popToRoot() {
        coordinator.push(.tripHome)
        coordinator.push(.luggageHome)
        
        coordinator.popToRoot()
        #expect(coordinator.path.isEmpty)
    }
    
    @Test("You should be able to remove an element by index")
    func popCount() {
        coordinator.push(.tripHome)
        coordinator.push(.luggageHome)
        coordinator.push(.tripHome)
        
        coordinator.pop(count: 2)
        #expect(coordinator.path.count == 1)
    }
    
    @Test("You should be able to add an element to the sheet")
    func presentSheet() {
        coordinator.presentSheet(.luggageHome)
        
        #expect(coordinator.sheet != nil)
    }
    
    @Test("You should be able to remove the element in the sheet")
    func dismissSheet() {
        coordinator.presentSheet(.luggageHome)
        coordinator.dismissSheet()
        
        #expect(coordinator.sheet == nil)
    }
    
//    @Test("It should build the view for the route")
//    func buildRoutes() {
//        
//        let tripView = coordinator.build(.tripHome)
//        let luggageView = coordinator.build(.luggageHome)
//        //TODO: change EmptyView to real screen name
//        #expect(String(describing: type(of: tripView)).contains("EmptyView"))
//        #expect(String(describing: type(of: luggageView)).contains("BagsView"))
//    }
}
