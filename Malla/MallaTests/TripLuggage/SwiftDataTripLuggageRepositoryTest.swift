//
//  SwiftDataTripLuggageRepositoryTest.swift
//  MallaTests
//
//  Created by Pedro Monge Silveira on 07/12/26.
//
import Foundation
import Testing
import SwiftData
@testable import Malla

/// Integration tests for ``SwiftDataTripLuggageRepository`` CRUD and existence checks.
@Suite(.serialized)
@MainActor
struct SwiftDataTripLuggageRepositoryTest {

    private let mock = TripLuggageMock()

    // MARK: - add

    @Test func addPersisteTripEItens() async throws {
        let (sut, container) = try mock.makeSUT()
        let trip = try mock.seedTrip(in: container)
        let item = try mock.seedItem(in: container)
        let luggage = mock.makeLuggage(tripID: trip.id, items: [mock.makeDomainItem(from: item)])

        try await sut.add(luggage)

        let saved = try mock.fetchLuggage(id: luggage.id, in: container)
        #expect(saved?.name == luggage.name)
        #expect(saved?.trip?.id == trip.id)
        #expect(saved?.items?.map(\.id) == [item.id])
    }

    @Test func addAceitaMalaVazia() async throws {
        let (sut, container) = try mock.makeSUT()
        let trip = try mock.seedTrip(in: container)
        let luggage = mock.makeLuggage(tripID: trip.id)

        try await sut.add(luggage)

        let saved = try mock.fetchLuggage(id: luggage.id, in: container)
        #expect(saved != nil)
        #expect(saved?.items?.isEmpty == true)
    }

    @Test func addFalhaQuandoTripNaoExiste() async throws {
        let (sut, container) = try mock.makeSUT()
        _ = container

        await #expect(throws: TripLuggageUseCaseError.self) {
            try await sut.add(mock.makeLuggage(tripID: UUID()))
        }
    }

    @Test func addFalhaQuandoItemNaoExiste() async throws {
        let (sut, container) = try mock.makeSUT()
        let trip = try mock.seedTrip(in: container)
        let itemFantasma = Items(id: UUID(), name: "x", quantity: 1, size: nil, isEssencial: false)

        await #expect(throws: TripLuggageUseCaseError.self) {
            try await sut.add(mock.makeLuggage(tripID: trip.id, items: [itemFantasma]))
        }
    }

    // MARK: - get

    @Test func getDevolveDominio() async throws {
        let (sut, container) = try mock.makeSUT()
        let trip = try mock.seedTrip(in: container)
        let item = try mock.seedItem(in: container)
        let seeded = try mock.seedLuggage(in: container, trip: trip, itens: [item])

        let result = try await sut.get(luggageIDs: seeded.id)

        #expect(result?.id == seeded.id)
        #expect(result?.name == seeded.name)
        #expect(result?.tripID == trip.id)
        #expect(result?.items.map(\.id) == [item.id])
    }

    @Test func getRetornaNilQuandoNaoExiste() async throws {
        let (sut, _) = try mock.makeSUT()

        let result = try await sut.get(luggageIDs: UUID())

        #expect(result == nil)
    }

    @Test func getFalhaQuandoMalaSemTrip() async throws {
        let (sut, container) = try mock.makeSUT()
        let seeded = try mock.seedLuggage(in: container, trip: nil)

        await #expect(throws: TripLuggageUseCaseError.self) {
            try await sut.get(luggageIDs: seeded.id)
        }
    }

    // MARK: - update

    @Test func updateAlteraNome() async throws {
        let (sut, container) = try mock.makeSUT()
        let trip = try mock.seedTrip(in: container)
        let seeded = try mock.seedLuggage(in: container, trip: trip)

        try await sut.update(mock.makeLuggage(id: seeded.id, name: "Mala nova", tripID: trip.id))

        let saved = try mock.fetchLuggage(id: seeded.id, in: container)
        #expect(saved?.name == "Mala nova")
    }

    @Test func updateTrocaTrip() async throws {
        let (sut, container) = try mock.makeSUT()
        let tripA = try mock.seedTrip(in: container)
        let tripB = try mock.seedTrip(in: container)
        let seeded = try mock.seedLuggage(in: container, trip: tripA)

        try await sut.update(mock.makeLuggage(id: seeded.id, tripID: tripB.id))

        let saved = try mock.fetchLuggage(id: seeded.id, in: container)
        #expect(saved?.trip?.id == tripB.id)
    }

    @Test func updateRemoveItemQueSaiu() async throws {
        let (sut, container) = try mock.makeSUT()
        let trip = try mock.seedTrip(in: container)
        let itemA = try mock.seedItem(in: container, name: "A")
        let itemB = try mock.seedItem(in: container, name: "B")
        let seeded = try mock.seedLuggage(in: container, trip: trip, itens: [itemA, itemB])

        try await sut.update(mock.makeLuggage(id: seeded.id, tripID: trip.id, items: [mock.makeDomainItem(from: itemA)]))

        let saved = try mock.fetchLuggage(id: seeded.id, in: container)
        #expect(saved?.items?.map(\.id) == [itemA.id])
        #expect(try mock.fetchItem(id: itemB.id, in: container) == nil)
    }

    @Test func updateAdicionaItem() async throws {
        let (sut, container) = try mock.makeSUT()
        let trip = try mock.seedTrip(in: container)
        let itemA = try mock.seedItem(in: container, name: "A")
        let itemB = try mock.seedItem(in: container, name: "B")
        let seeded = try mock.seedLuggage(in: container, trip: trip, itens: [itemA])

        try await sut.update(
            mock.makeLuggage(
                id: seeded.id,
                tripID: trip.id,
                items: [mock.makeDomainItem(from: itemA), mock.makeDomainItem(from: itemB)]
            )
        )

        let saved = try mock.fetchLuggage(id: seeded.id, in: container)
        #expect(Set(saved?.items?.map(\.id) ?? []) == Set([itemA.id, itemB.id]))
    }

    @Test func updateFalhaQuandoMalaNaoExiste() async throws {
        let (sut, container) = try mock.makeSUT()
        let trip = try mock.seedTrip(in: container)

        await #expect(throws: TripLuggageUseCaseError.self) {
            try await sut.update(mock.makeLuggage(tripID: trip.id))
        }
    }

    // MARK: - delete

    @Test func deleteApagaMalaEItens() async throws {
        let (sut, container) = try mock.makeSUT()
        let trip = try mock.seedTrip(in: container)
        let item = try mock.seedItem(in: container)
        let seeded = try mock.seedLuggage(in: container, trip: trip, itens: [item])

        try await sut.delete(luggageId: [seeded.id])

        #expect(try mock.fetchLuggage(id: seeded.id, in: container) == nil)
        #expect(try mock.fetchItem(id: item.id, in: container) == nil)
    }

    @Test func deleteIgnoraListaVazia() async throws {
        let (sut, _) = try mock.makeSUT()

        try await sut.delete(luggageId: [])
    }

    @Test func deleteIgnoraIDInexistente() async throws {
        let (sut, _) = try mock.makeSUT()

        try await sut.delete(luggageId: [UUID()])
    }
}
