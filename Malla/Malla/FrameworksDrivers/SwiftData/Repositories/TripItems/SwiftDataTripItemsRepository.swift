//
//  SwiftDataTripItemsRepository.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 30/11/26.
//

import Foundation
import SwiftData

/// SwiftData implementation of ``TripItemsRepository``.
///
/// Scopes items by trip so the same bag can be reused across trips. Checklist reads
/// and custom item creation use ``ChecklistStorage`` to select the same persisted list,
/// even after the last item in a legacy return list has been removed.
@ModelActor
actor SwiftDataTripItemsRepository: TripItemsRepository {

    // MARK: - Helpers

    private var storage: ChecklistStorage { ChecklistStorage(modelContext: modelContext) }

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
                model.isReturn = try storage.resolveChecklistSource(for: trip)
            }

            let luggage = try storage.resolveOrCreateLuggage(by: id)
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

        guard let luggage = try storage.fetchTripLuggage(by: id) else {
            if try storage.fetchRegisteredLuggage(by: id) != nil {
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
        let removed = scopedItems.filter { target.contains($0.id) }
        do {
            // Also remember a packed extra removed after switching to a different purpose.
            let keys = removed.filter { !$0.isReturn && !$0.isCustom }.compactMap(\.catalogID)
            if !keys.isEmpty, let expectedTripID, let trip = try fetchTrip(by: expectedTripID) {
                trip.excludedChecklistIDs = Set(trip.excludedChecklistIDs ?? []).union(keys).sorted()
            }
            for item in removed { modelContext.delete(item) }
            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw error
        }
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
        model.isQuantityEdited = true
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw error
        }
    }

    func updateChecked(id: UUID, isChecked: Bool) async throws {
        var descriptor = FetchDescriptor<TripItemModel>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1

        guard let model = try modelContext.fetch(descriptor).first else {
            throw ItemsUseCaseError.notFound
        }

        guard model.isChecked != isChecked else { return }

        if let tripID = effectiveTripID(of: model) {
            let trip = model.trip?.id == tripID ? model.trip : try fetchTrip(by: tripID)
            trip?.isChecklistManuallyCompleted = false
        }

        model.isChecked = isChecked

        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw error
        }
    }

    func saveChecklistEdits(_ edits: ChecklistEdits) async throws {
        guard let trip = try fetchTrip(by: edits.tripID) else { throw TripError.notFound }
        do {
            let source = try storage.resolveChecklistSource(for: trip)
            let ids = edits.luggageIDs
            let registered = try modelContext.fetchCount(FetchDescriptor<LuggageModel>(
                predicate: #Predicate { ids.contains($0.id) }
            ))
            guard registered == ids.count else { throw ItemsUseCaseError.notFound }

            let rows = try storage.getLuggages(by: ids).flatMap { $0.items ?? [] }.filter {
                effectiveTripID(of: $0) == edits.tripID && $0.isReturn == source
            }
            let changed = edits.removals.union(edits.quantities.keys)
            guard changed.isSubset(of: Set(rows.map(\.id))) else { throw ItemsUseCaseError.notFound }

            var excluded = Set(trip.excludedChecklistIDs ?? [])
            for row in rows {
                if edits.removals.contains(row.id) {
                    if !source, !row.isCustom, let key = row.catalogID { excluded.insert(key) }
                    modelContext.delete(row)
                } else if let quantity = edits.quantities[row.id] {
                    row.quantity = quantity
                    row.isQuantityEdited = true
                }
            }
            if !edits.removals.isEmpty { trip.excludedChecklistIDs = excluded.sorted() }
            for item in edits.additions {
                guard let bagID = item.luggageID else { throw ItemsUseCaseError.notFound }
                let bag = try storage.resolveOrCreateLuggage(by: bagID)
                let row = TripItemMapper.toModel(item)
                row.isReturn = source
                modelContext.insert(row)
                row.trip = trip
                row.luggage = bag
            }
            if !edits.additions.isEmpty { trip.isChecklistManuallyCompleted = false }
            trip.luggage = ids
            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw error
        }
    }

    func resetChecklist(tripID: UUID) async throws {
        guard let trip = try fetchTrip(by: tripID) else { throw TripError.notFound }
        guard trip.isReturnCompleted != true else { throw TripError.invalidData }

        do {
            let rows = try storage.activeChecklistRows(for: [trip])
            for item in rows[tripID] ?? [] where item.isChecked {
                item.isChecked = false
            }
            trip.isChecklistManuallyCompleted = false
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
        let luggages = try storage.getLuggages(by: ids)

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
        let unresolved = trip.usesLegacyReturnItems == nil
        let isReturn = try storage.resolveChecklistSource(for: trip)
        if unresolved {
            do {
                try modelContext.save()
            } catch {
                modelContext.rollback()
                throw error
            }
        }
        return try await getItems(luggages: ids, tripID: tripID, isReturn: isReturn)
    }
}
