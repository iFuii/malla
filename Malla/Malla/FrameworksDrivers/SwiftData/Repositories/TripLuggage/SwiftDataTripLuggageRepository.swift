//
//  SwiftDataTripLuggageRepository.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 07/12/26.
//

import Foundation
import SwiftData

/// SwiftData implementation of ``TripLuggageRepository``.
@ModelActor
actor SwiftDataTripLuggageRepository: TripLuggageRepository {

    // MARK: Helpers

    private func fetchTrip(id: UUID) throws -> TripModel {
        let descriptor = FetchDescriptor<TripModel>(
            predicate: #Predicate { $0.id == id }
        )
        guard let model = try modelContext.fetch(descriptor).first else {
            throw TripLuggageUseCaseError.emptyTrip
        }
        return model
    }

    private func fetchLuggage(id: UUID) throws -> TripLuggageModel {
        let descriptor = FetchDescriptor<TripLuggageModel>(
            predicate: #Predicate { $0.id == id }
        )
        guard let model = try modelContext.fetch(descriptor).first else {
            throw TripLuggageUseCaseError.notFound
        }
        return model
    }

    private func fetchItems(ids: [UUID]) throws -> [TripItemModel] {
        guard !ids.isEmpty else { return [] }

        let descriptor = FetchDescriptor<TripItemModel>(
            predicate: #Predicate { ids.contains($0.id) }
        )
        let models = try modelContext.fetch(descriptor)

        let found = Set(models.map(\.id))
        if ids.contains(where: { !found.contains($0) }) {
            throw TripLuggageUseCaseError.emptyItems
        }
        return models
    }

    // MARK: TripLuggageRepository

    func add(_ luggage: TripLuggage) async throws {
        let tripModel = try fetchTrip(id: luggage.tripID)
        let itemModels = try fetchItems(ids: luggage.items.map(\.id))

        for item in itemModels {
            item.trip = tripModel
            item.tripID = tripModel.id
        }

        let model = TripLuggageMapper.toModel(
            luggage,
            trip: tripModel,
            items: itemModels
        )

        modelContext.insert(model)
        try modelContext.save()
    }

    func delete(luggageId ids: [UUID]) async throws {
        guard !ids.isEmpty else { return }

        let descriptor = FetchDescriptor<TripLuggageModel>(
            predicate: #Predicate { ids.contains($0.id) }
        )
        let models = try modelContext.fetch(descriptor)

        for model in models {
            for item in model.items ?? [] {
                modelContext.delete(item)
            }
            modelContext.delete(model)
        }

        try modelContext.save()
    }

    func update(_ luggage: TripLuggage) async throws {
        let model = try fetchLuggage(id: luggage.id)
        let tripModel: TripModel
        if model.trip?.id == luggage.tripID, let currentTrip = model.trip {
            tripModel = currentTrip
        } else {
            tripModel = try fetchTrip(id: luggage.tripID)
        }

        let updatedItems = try fetchItems(ids: luggage.items.map(\.id))
        let updatedIDs = Set(updatedItems.map(\.id))

        for previous in (model.items ?? []) where !updatedIDs.contains(previous.id) {
            modelContext.delete(previous)
        }

        for item in updatedItems {
            item.luggage = model
            item.trip = tripModel
            item.tripID = tripModel.id
        }
        TripLuggageMapper.apply(luggage, to: model, trip: tripModel, items: updatedItems)
        try modelContext.save()
    }

    func get(luggageIDs id: UUID) async throws -> TripLuggage? {
        let descriptor = FetchDescriptor<TripLuggageModel>(
            predicate: #Predicate { $0.id == id }
        )

        guard let model = try modelContext.fetch(descriptor).first else {
            return nil
        }
        return try TripLuggageMapper.toEntity(model)
    }

    func tripExists(id: UUID) async throws -> Bool {
        let descriptor = FetchDescriptor<TripModel>(
            predicate: #Predicate { $0.id == id }
        )
        return try modelContext.fetchCount(descriptor) > 0
    }
}

