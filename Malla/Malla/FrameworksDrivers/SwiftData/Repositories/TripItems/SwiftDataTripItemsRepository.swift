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
/// Scopes item reads, deletions, and outbound-to-return copies by `tripID` so multiple trips
/// sharing the same registered ``LuggageModel`` keep completely independent checklists.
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

    /// Fetches an existing ``TripModel`` by identifier, or `nil` when no trip matches.
    private func fetchTrip(by id: UUID) throws -> TripModel? {
        var descriptor = FetchDescriptor<TripModel>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    /// Resolves the effective owning trip identifier of a persisted item, falling back to its
    /// `trip` relationship for records persisted prior to the `tripID` column.
    private func effectiveTripID(of item: TripItemModel) -> UUID? {
        item.tripID ?? item.trip?.id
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

    private func resolveChecklistSource(for trip: TripModel) throws -> Bool {
        if let usesLegacyReturnItems = trip.usesLegacyReturnItems {
            return usesLegacyReturnItems
        }

        let luggages = try getLuggages(by: trip.luggage ?? [])
        let hasReturnItems = luggages.contains { luggage in
            (luggage.items ?? []).contains { item in
                item.isReturn &&
                effectiveTripID(of: item) == trip.id
            }
        }
        trip.usesLegacyReturnItems = hasReturnItems

        do {
            try modelContext.save()
            return hasReturnItems
        } catch {
            modelContext.rollback()
            throw error
        }
    }

    // MARK: - Create / update / delete

    /// Persists a new item linked to the given luggage identifier and owning trip scope.
    ///
    /// - Parameters:
    ///   - item: Domain item value to persist (carrying optional ``Items/tripID``).
    ///   - id: Identifier of an existing ``TripLuggageModel`` or registered ``LuggageModel``.
    func create(_ item: Items, luggage id: UUID) async throws {
        do {
            let model = TripItemMapper.toModel(item)

            var trip: TripModel?

            if let tripID = item.tripID {
                trip = try fetchTrip(by: tripID)
            }

            if item.isCustom, let trip {
                model.isReturn = try resolveChecklistSource(for: trip)
            }

            let luggage = try resolveOrCreateLuggage(by: id)
            if item.tripID == nil {
                trip = luggage.trip
            }

            model.tripID = item.tripID ?? trip?.id
            modelContext.insert(model)
            model.luggage = luggage
            model.trip = trip

            if !model.isChecked {
                model.trip?.isChecklistManuallyCompleted = false
            }

            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw error
        }
    }

    /// Deletes the items with the given identifiers from the specified luggage within `tripID`.
    ///
    /// - Parameters:
    ///   - ids: Identifiers of the items to delete.
    ///   - id: Identifier of the owning luggage.
    ///   - tripID: Optional owning trip identifier to prevent cross-trip deletions.
    func delete(item ids: [UUID], luggage id: UUID, tripID: UUID?) async throws {
        guard !ids.isEmpty else { throw ItemsUseCaseError.emptyIds }

        guard let luggage = try fetchTripLuggage(by: id) else {
            if try fetchRegisteredLuggage(by: id) != nil {
                throw ItemsUseCaseError.emptyLuggage
            }
            throw ItemsUseCaseError.notFound
        }

        let expectedTripID = tripID ?? luggage.trip?.id
        let scopedItems = (luggage.items ?? []).filter {
            effectiveTripID(of: $0) == expectedTripID
        }

        guard !scopedItems.isEmpty else {
            throw ItemsUseCaseError.emptyLuggage
        }

        let target = Set(ids)
        for item in scopedItems where target.contains(item.id) {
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

        if !isChecked,
           let tripID = effectiveTripID(of: model),
           let trip = try fetchTrip(by: tripID) {
            trip.isChecklistManuallyCompleted = false
        }

        model.isChecked = isChecked

        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw error
        }
    }

    // MARK: - Reads

    func getItems(ids: [UUID]) async throws -> [Items] {
        guard !ids.isEmpty else { return [] }

        let descriptor = FetchDescriptor<TripItemModel>(
            predicate: #Predicate { ids.contains($0.id) }
        )

        return try modelContext.fetch(descriptor).map(TripItemMapper.toEntity)
    }

    func getItems(luggages ids: [UUID], tripID: UUID?, isReturn: Bool) async throws -> [Items] {
        guard !ids.isEmpty else { return [] }
        let luggages = try getLuggages(by: ids)

        return luggages
            .flatMap { luggage -> [TripItemModel] in
                let expectedTripID = tripID ?? luggage.trip?.id
                return (luggage.items ?? []).filter { item in
                    item.isReturn == isReturn
                        && effectiveTripID(of: item) == expectedTripID
                }
            }
            .map(TripItemMapper.toEntity)
    }

    func getChecklistItems(luggages ids: [UUID], tripID: UUID) async throws -> [Items] {
        guard let trip = try fetchTrip(by: tripID) else {
            throw ItemsUseCaseError.notFound
        }
        let isReturn = try resolveChecklistSource(for: trip)
        return try await getItems(luggages: ids, tripID: tripID, isReturn: isReturn)
    }

    // MARK: - Outbound → return

    func closeOutbound(luggages ids: [UUID], tripID: UUID?) async throws {
        let luggages = try getLuggages(by: ids)
        let items = luggages.flatMap { luggage -> [TripItemModel] in
            let expectedTripID = tripID ?? luggage.trip?.id
            return (luggage.items ?? []).filter {
                effectiveTripID(of: $0) == expectedTripID
            }
        }

        // Idempotent: the return list already exists for this trip scope, nothing to copy.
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
                isCustom: item.isCustom,
                tripID: effectiveTripID(of: item) ?? tripID
            )
            copy.luggage = item.luggage
            copy.trip = item.trip
            modelContext.insert(copy)
        }

        try modelContext.save()
    }
}
