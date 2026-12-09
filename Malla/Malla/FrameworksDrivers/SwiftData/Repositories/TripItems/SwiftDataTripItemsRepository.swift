//
//  SwiftDataItemsRepository.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 30/11/26.
//

import Foundation
import SwiftData

/// SwiftData implementation of ``TripItemsRepository``.
///
/// [CHANGED] `getItems(luggage:)` was replaced by `getItems(luggages:isReturn:)`, which answers the
/// checklist: every item of the trip's luggages, from a single leg (outbound or return).
///
///  `updateChecked` persists the checklist state, and `closeOutbound` creates the return list
/// by copying the outbound items unchecked. Both used to live in `TripModel` as JSON.
@ModelActor
actor SwiftDataTripItemsRepository: TripItemsRepository {

    // MARK: - Helpers

    /// Fetches an existing ``TripLuggageModel`` by identifier without mutating the store.
    private func fetchTripLuggage(by id: UUID) throws -> TripLuggageModel? {
        var descriptor = FetchDescriptor<TripLuggageModel>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    /// Fetches an existing registered ``LuggageModel`` by identifier.
    private func fetchRegisteredLuggage(by id: UUID) throws -> LuggageModel? {
        var descriptor = FetchDescriptor<LuggageModel>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    /// Resolves the ``TripLuggageModel`` for `id`, materializing a bridge record when `id`
    /// belongs to a registered ``LuggageModel``.
    ///
    /// Registered bags are stored in ``LuggageModel`` and referenced by identifier in
    /// ``Trip/luggageIDs``. Bridging on first write preserves SwiftData's inverse relationship
    /// with ``TripItemModel`` while keeping the domain layer free of persistence models.
    private func resolveOrCreateLuggage(by id: UUID) throws -> TripLuggageModel {
        if let existing = try fetchTripLuggage(by: id) {
            return existing
        }

        guard let registered = try fetchRegisteredLuggage(by: id) else {
            throw ItemsUseCaseError.notFound
        }

        let bridged = TripLuggageModel(
            id: registered.id,
            name: registered.name,
            litersTotal: registered.liters,
            trip: nil,
            itens: []
        )
        modelContext.insert(bridged)
        return bridged
    }

    private func getLuggages(by ids: [UUID]) throws -> [TripLuggageModel] {
        guard !ids.isEmpty else { return [] }
        let descriptor = FetchDescriptor<TripLuggageModel>(
            predicate: #Predicate { ids.contains($0.id) }
        )
        return try modelContext.fetch(descriptor)
    }

    /// Maps a persisted model into the domain value.
    private func makeItem(_ model: TripItemModel) -> Items {
        Items(
            id: model.id,
            name: model.name,
            quantity: model.quantity,
            size: model.size,
            isEssencial: model.isEssencial,
            isChecked: model.isChecked,
            isReturn: model.isReturn,
            isCustom: model.isCustom,
            luggageID: model.luggage?.id
        )
    }

    // MARK: - Create / update / delete

    /// Persists a new item linked to the given luggage identifier.
    ///
    /// - Parameters:
    ///   - item: Domain item value to persist.
    ///   - id: Identifier of an existing ``TripLuggageModel`` or registered ``LuggageModel``.
    func create(_ item: Items, luggage id: UUID) async throws {
        let luggage = try resolveOrCreateLuggage(by: id)

        let model = TripItemModel(
            id: item.id,
            name: item.name,
            quantity: item.quantity,
            size: item.size,
            isEssencial: item.isEssencial,
            isChecked: item.isChecked,
            isReturn: item.isReturn,
            isCustom: item.isCustom
        )

        modelContext.insert(model)
        model.luggage = luggage
        model.trip = luggage.trip
        try modelContext.save()
    }

    /// Deletes the items with the given identifiers from the specified luggage.
    ///
    /// - Parameters:
    ///   - ids: Identifiers of the items to delete.
    ///   - id: Identifier of the owning luggage.
    func delete(item ids: [UUID], luggage id: UUID) async throws {
        guard !ids.isEmpty else { throw ItemsUseCaseError.emptyIds }

        guard let luggage = try fetchTripLuggage(by: id) else {
            if try fetchRegisteredLuggage(by: id) != nil {
                throw ItemsUseCaseError.emptyLuggage
            }
            throw ItemsUseCaseError.notFound
        }

        guard let items = luggage.items, !items.isEmpty else {
            throw ItemsUseCaseError.emptyLuggage
        }

        let target = Set(ids)
        for item in items where target.contains(item.id) {
            modelContext.delete(item)
        }

        try modelContext.save()
    }

    func updateQuantity(id: UUID, quantity: Int) async throws {
        var descriptor = FetchDescriptor<TripItemModel>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1

        guard let model = try modelContext.fetch(descriptor).first else {
            throw ItemsUseCaseError.notFound
        }

        model.quantity = quantity
        try modelContext.save()
    }

    func updateChecked(id: UUID, isChecked: Bool) async throws {
        var descriptor = FetchDescriptor<TripItemModel>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1

        guard let model = try modelContext.fetch(descriptor).first else {
            throw ItemsUseCaseError.notFound
        }

        model.isChecked = isChecked
        try modelContext.save()
    }

    // MARK: - Reads

    func getItems(ids: [UUID]) async throws -> [Items] {
        guard !ids.isEmpty else { return [] }

        let descriptor = FetchDescriptor<TripItemModel>(
            predicate: #Predicate { ids.contains($0.id) }
        )

        return try modelContext.fetch(descriptor).map(makeItem)
    }

    func getItems(luggages ids: [UUID], isReturn: Bool) async throws -> [Items] {
        let luggages = try getLuggages(by: ids)

        return luggages
            .flatMap { $0.items ?? [] }
            .filter { $0.isReturn == isReturn }
            .map(makeItem)
    }

    // MARK: - Outbound → return

    func closeOutbound(luggages ids: [UUID]) async throws {
        let luggages = try getLuggages(by: ids)
        let items = luggages.flatMap { $0.items ?? [] }

        // Idempotent: the return list already exists, nothing to copy.
        guard !items.contains(where: { $0.isReturn }) else { return }

        for item in items where !item.isReturn {
            let copy = TripItemModel(
                id: UUID(),
                name: item.name,
                quantity: item.quantity,
                size: item.size,
                isEssencial: item.isEssencial,
                isChecked: false,
                isReturn: true,
                isCustom: item.isCustom
            )
            copy.luggage = item.luggage
            copy.trip = item.trip
            modelContext.insert(copy)
        }

        try modelContext.save()
    }
}
