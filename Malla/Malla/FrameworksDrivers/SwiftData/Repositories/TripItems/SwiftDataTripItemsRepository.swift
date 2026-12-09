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

    private func getLuggage(by id: UUID) throws -> TripLuggageModel {
        var descriptor = FetchDescriptor<TripLuggageModel>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1

        guard let model = try modelContext.fetch(descriptor).first else {
            throw ItemsUseCaseError.notFound
        }

        return model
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

    func create(_ item: Items, luggage id: UUID) async throws {
        let luggage = try getLuggage(by: id)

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

    func delete(item ids: [UUID], luggage id: UUID) async throws {
        guard !ids.isEmpty else { throw ItemsUseCaseError.emptyIds }

        let luggage = try getLuggage(by: id)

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
