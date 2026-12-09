//
//  MockLuggageRepository.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 02/12/26.
//
import Foundation
import Testing
@testable import Malla


/// In-memory ``LuggageRepository`` test double recording calls and supporting stubbed errors.
final class MockLuggageRepository: LuggageRepository, @unchecked Sendable {
    func getAllLuggages() async throws -> [Malla.Luggage]? {
        if let errorToThrow { throw errorToThrow }
        return addedLuggages.isEmpty ? nil : addedLuggages
    }
    
    private(set) var addedLuggages: [Luggage] = []
    private(set) var getLuggageCalls: [UUID] = []
    var errorToThrow: Error?
    var returnNilOnGetLuggage: Bool = false
    
    func add(_ luggage: Luggage) async throws {
        if let errorToThrow { throw errorToThrow }
        addedLuggages.append(luggage)
    }
    
    func delete(id: UUID) async throws {
        if let errorToThrow { throw errorToThrow }
        guard addedLuggages.contains(where: { $0.id == id }) else {
            throw LuggageError.notFound
        }
        addedLuggages.removeAll(where: { $0.id == id })
    }
    func update(_ luggage: Luggage) async throws {
        if let errorToThrow { throw errorToThrow }
        guard let index = addedLuggages.firstIndex(where: { $0.id == luggage.id }) else {
            throw LuggageError.notFound
        }
        addedLuggages[index] = luggage
        
    }
    func getLuggage(id: UUID) async throws -> Luggage? {
        getLuggageCalls.append(id)
        if let errorToThrow { throw errorToThrow }
        if returnNilOnGetLuggage { return nil }
        let luggage = addedLuggages.first { $0.id == id }
        if luggage == nil {
            throw LuggageError.notFound
        }
        return luggage
    }
    
}
