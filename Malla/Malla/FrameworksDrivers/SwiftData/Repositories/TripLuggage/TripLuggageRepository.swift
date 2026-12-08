//
//  TripLuggageRepository.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 30/11/26.
//
import Foundation

protocol TripLuggageRepository: Sendable {
    func add(_ luggage: TripLuggage) async throws
    func delete(luggageId: [UUID]) async throws
    func update(_ luggage: TripLuggage) async throws
    func get(luggageIDs: UUID) async throws -> TripLuggage?
    func tripExists(id: UUID) async throws -> Bool

}
