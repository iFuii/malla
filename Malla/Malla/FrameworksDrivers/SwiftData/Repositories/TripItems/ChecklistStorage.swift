import Foundation
import SwiftData

/// Shared lookups for item writes and trip edits. The caller owns the save and rollback.
nonisolated struct ChecklistStorage {
    let modelContext: ModelContext

    /// Stage manual changes without replacing bag IDs or committing the transaction.
    /// The trip repository still needs the old bag list when it updates suggestions.
    func apply(_ edits: ChecklistEdits, to trip: TripModel) throws {
        guard trip.id == edits.tripID else { throw ItemsUseCaseError.notFound }
        let source = try resolveChecklistSource(for: trip)
        let ids = edits.luggageIDs
        let registered = try modelContext.fetchCount(FetchDescriptor<LuggageModel>(
            predicate: #Predicate { ids.contains($0.id) }
        ))
        guard registered == ids.count else { throw ItemsUseCaseError.notFound }

        let rows = try getLuggages(by: ids).flatMap { $0.items ?? [] }.filter {
            ($0.tripID ?? $0.trip?.id) == edits.tripID && $0.isReturn == source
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
            let bag = try resolveOrCreateLuggage(by: bagID)
            let row = TripItemMapper.toModel(item)
            row.isReturn = source
            modelContext.insert(row)
            row.trip = trip
            row.luggage = bag
        }
        if !edits.additions.isEmpty { trip.isChecklistManuallyCompleted = false }
    }

    /// Fetches an existing ``TripLuggageModel`` by identifier without mutating the store.
    func fetchTripLuggage(by id: UUID) throws -> TripLuggageModel? {
        var descriptor = FetchDescriptor<TripLuggageModel>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    /// Fetches an existing registered ``LuggageModel`` by identifier.
    func fetchRegisteredLuggage(by id: UUID) throws -> LuggageModel? {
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
    func resolveOrCreateLuggage(by id: UUID) throws -> TripLuggageModel {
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

    func getLuggages(by ids: [UUID]) throws -> [TripLuggageModel] {
        guard !ids.isEmpty else { return [] }
        var descriptor = FetchDescriptor<TripLuggageModel>(
            predicate: #Predicate { ids.contains($0.id) }
        )
        descriptor.relationshipKeyPathsForPrefetching = [\.items]
        return try modelContext.fetch(descriptor)
    }

    /// Reads shared bags once, matching each row to both its owning trip and a bag on that trip.
    private func scopedRows(for trips: [TripModel]) throws -> [UUID: [TripItemModel]] {
        var bagIDsByTrip: [UUID: Set<UUID>] = [:]
        for trip in trips {
            bagIDsByTrip[trip.id] = Set(trip.luggage ?? [])
        }
        let bagIDs = Set(bagIDsByTrip.values.joined())
        let bags = try getLuggages(by: Array(bagIDs))
        var rows: [UUID: [TripItemModel]] = [:]
        for bag in bags {
            for item in bag.items ?? [] {
                guard let owner = item.tripID ?? item.trip?.id,
                      bagIDsByTrip[owner]?.contains(bag.id) == true else { continue }
                rows[owner, default: []].append(item)
            }
        }
        return rows
    }

    /// Card reads and resets use the same legacy source as the detail screen.
    /// Ignore deleted registered bags, just as the checklist does when loading.
    func activeChecklistRows(for trips: [TripModel]) throws -> [UUID: [TripItemModel]] {
        let scoped = try scopedRows(for: trips)
        guard !scoped.isEmpty else { return [:] }
        let registered = try modelContext.fetch(FetchDescriptor<LuggageModel>())
        let visibleIDs = Set(registered.map(\.id))
        var result: [UUID: [TripItemModel]] = [:]
        for trip in trips {
            guard let rows = scoped[trip.id] else { continue }
            let source = checklistSource(for: trip, rows: rows)
            result[trip.id] = rows.filter { item in
                guard let bag = item.luggage else { return false }
                return item.isReturn == source && visibleIDs.contains(bag.id)
            }
        }
        return result
    }

    private func checklistSource(for trip: TripModel, rows: [TripItemModel]) -> Bool {
        trip.usesLegacyReturnItems ?? rows.contains(where: \.isReturn)
    }

    func resolveChecklistSource(for trip: TripModel) throws -> Bool {
        if let source = trip.usesLegacyReturnItems { return source }
        let rows = try scopedRows(for: [trip])
        let source = checklistSource(for: trip, rows: rows[trip.id] ?? [])
        trip.usesLegacyReturnItems = source
        return source
    }
}
