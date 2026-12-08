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
    func getAllLuggages() async throws -> [Malla.Luggage]? {
        for luggage in addedLuggages {
            return addedLuggages
        }
        return nil
    }
    
    private(set) var addedLuggages: [Luggage] = []
    
    func add(_ luggage: Luggage) async throws {
        addedLuggages.append(luggage)
    }
    
    func delete(id: UUID) async throws {
        guard addedLuggages.contains(where: { $0.id == id }) else {
            throw LuggageError.notFound
        }
        addedLuggages.removeAll(where: { $0.id == id })
    }
    func update(_ luggage: Luggage) async throws {
        guard let index = addedLuggages.firstIndex(where: { $0.id == luggage.id }) else {
            throw LuggageError.notFound
        }
        addedLuggages[index] = luggage
        
    }
    func getLuggage(id: UUID) async throws -> Luggage? {
        let luggage = addedLuggages.first { $0.id == id }
        if luggage == nil {
            throw LuggageError.notFound
        }
        return luggage
    }
    
}
