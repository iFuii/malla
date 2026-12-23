import Foundation
import SwiftData

/// Shared lookups for item writes and trip edits. The caller owns the save and rollback.
nonisolated struct ChecklistStorage {
    let modelContext: ModelContext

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
        let descriptor = FetchDescriptor<TripLuggageModel>(
            predicate: #Predicate { ids.contains($0.id) }
        )
        return try modelContext.fetch(descriptor)
    }

    func resolveChecklistSource(for trip: TripModel) throws -> Bool {
        if let usesLegacyReturnItems = trip.usesLegacyReturnItems {
            return usesLegacyReturnItems
        }

        let luggages = try getLuggages(by: trip.luggage ?? [])
        let hasReturnItems = luggages.contains { luggage in
            (luggage.items ?? []).contains { item in
                item.isReturn &&
                (item.tripID ?? item.trip?.id) == trip.id
            }
        }
        trip.usesLegacyReturnItems = hasReturnItems

        return hasReturnItems
    }
}
