//
//  CitySearchViewModel.swift
//  Malla
//
//  Created by Julio Sampaio on 08/12/26.
//

import Foundation
import Observation

@MainActor
@Observable
final class CitySearchViewModel {
    var query: String = "" {
        didSet {
            guard query != oldValue else { return }
            scheduleSearch()
        }
    }
    
    private(set) var results: [Municipality] = []
    private(set) var isLoading = false
    private(set) var errorMessage: String?
    
    private struct IndexedCity: Sendable {
        let municipality: Municipality
        let normalizedName: String
    }
    
    private let getCities: any GetCitiesInputBoundary
    private var indexedCities: [IndexedCity] = []
    private var fetchTask: Task<Void, Never>?
    private var filterTask: Task<Void, Never>?
    
    init(getCities: any GetCitiesInputBoundary) {
        self.getCities = getCities
    }
    
    func loadCities(for uf: UFModel?) async {
        fetchTask?.cancel()
        filterTask?.cancel()
        
        guard let uf else {
            indexedCities = []
            results = []
            errorMessage = nil
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        let task = Task {
            do {
                let cities = try await getCities.execute(uf: uf)
                guard !Task.isCancelled else { return }
                
                indexedCities = cities.map {
                    IndexedCity(municipality: $0, normalizedName: Self.normalize($0.name))
                }
                performSearch(for: query)
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }
                indexedCities = []
                results = []
                errorMessage = "Não foi possível carregar as cidades."
            }
            isLoading = false
        }
        
        fetchTask = task
        await task.value
    }
    
    private func scheduleSearch() {
        filterTask?.cancel()
        let currentQuery = query
        
        filterTask = Task {
            try? await Task.sleep(for: .milliseconds(200))
            guard !Task.isCancelled else { return }
            performSearch(for: currentQuery)
        }
    }
    
    private func performSearch(for rawQuery: String, limit: Int = 25) {
        let trimmed = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            results = Array(indexedCities.prefix(limit).map(\.municipality))
            return
        }
        
        let normalizedQuery = Self.normalize(trimmed)
        var matches: [Municipality] = []
        matches.reserveCapacity(min(limit, indexedCities.count))
        
        for item in indexedCities where item.normalizedName.contains(normalizedQuery) {
            matches.append(item.municipality)
            if matches.count == limit { break }
        }
        
        results = matches
    }
    
    private static func normalize(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "pt_BR"))
    }
}
