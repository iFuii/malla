//
//  ReadLuggageViewModel.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 03/12/26.
//
import Foundation

@Observable
class LuggageListViewModel {
    private let delete: DeleteLuggageUseCase
    private let get: GetLuggageUseCase
    
    var luggage: [Luggage] = []
    
    init(delete: DeleteLuggageUseCase, get: GetLuggageUseCase, luggage: [Luggage]) {
        self.delete = delete
        self.get = get
        self.luggage = luggage
    }
    
    func delete(_ id: UUID) async throws {
        try await delete.deleteLuggage(id)
    }
    
    func getAllLuggages() async throws -> [Luggage]? {
        return try await get.getAllLuggages()
    }
}
