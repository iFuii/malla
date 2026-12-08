//
//  LuggageListViewModel.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 03/12/26.
//
import Foundation
import Observation

/// ViewModel da tela "Minhas Bagagens": listagem, exclusão e estados de alerta.
/// Depende apenas dos protocolos de Input Boundary.
@Observable
class LuggageListViewModel {
    private let deleteUseCase: any DeleteLuggageInputBoundary
    private let getUseCase: any GetLuggageInputBoundary

    let sucessAlertMessage: String = "Bagagem deletada com sucesso"
    private(set) var errorAlertMessage: String = ""
    var showSucessAlert: Bool = false
    var showErrorAlert: Bool = false

    private(set) var luggages: [Luggage] = []
    private(set) var errorMessage: String?

    init(delete: any DeleteLuggageInputBoundary, get: any GetLuggageInputBoundary) {
        self.deleteUseCase = delete
        self.getUseCase = get
    }

    /// Exclui a bagagem e sinaliza o resultado pelos alertas.
    func delete(_ id: UUID) async {
        showSucessAlert = false
        showErrorAlert = false
        do {
            try await deleteUseCase.deleteLuggage(id)
            showSucessAlert = true
        } catch {
            errorAlertMessage = "Não foi possível deletar a sua bagagem"
            showErrorAlert = true
        }
    }

    func getAllLuggages() async throws -> [Luggage]? {
        try await getUseCase.getAllLuggages()
    }

    /// Carrega a lista exibida na tela.
    func load() async {
        errorMessage = nil
        do {
            luggages = try await getAllLuggages() ?? []
        } catch {
            let message = "Não foi possível carregar as bagagens."
            luggages = []
            errorMessage = message
            errorAlertMessage = message
            showSucessAlert = false
            showErrorAlert = true
        }
    }

    /// Exclui uma bagagem (menu de contexto) e recarrega a lista.
    func remove(_ bag: Luggage) async {
        await delete(bag.id)
        await load()
    }
}
