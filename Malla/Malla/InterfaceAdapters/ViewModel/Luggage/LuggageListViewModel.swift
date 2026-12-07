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
    let sucessAlertMessage: String = "Bagagem deletada com sucesso"
    let errorAlertMessage: String = "Não foi possível deletar a sua bagagem"
    var showSucessAlert: Bool = false
    var showErrorAlert: Bool = false
    
    
    init(delete: DeleteLuggageUseCase, get: GetLuggageUseCase) {
        self.delete = delete
        self.get = get
    }
    
    func delete(_ id: UUID) async throws {
        do {
            try await delete.deleteLuggage(id)
        } catch {
            showErrorAlert = true
        }
        
    }
    
    func getAllLuggages() async throws -> [Luggage]? {
        return try await get.getAllLuggages()
    }
}
