//
//  MockLuggageRepository.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 02/12/26.
//
import Foundation
import Testing
@testable import Malla


final class MockLuggageRepository: LuggageRepository {
    private(set) var addedLuggages: [Luggage] = []
    
    func add(_ luggage: Luggage) async throws {
        addedLuggages.append(luggage)
    }
    
    func delete(id: UUID) async throws {
        addedLuggages.removeAll(where: { $0.id == id })
    }
    func update(_ luggage: Luggage) async throws {}
    func getLuggage(id: UUID) async throws -> Luggage? {
        addedLuggages.first { $0.id == id }
    }
    
}
