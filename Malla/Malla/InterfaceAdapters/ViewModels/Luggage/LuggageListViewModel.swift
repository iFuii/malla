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
    var errorMessage = ""
    var showSucessAlert: Bool = false
    var showErrorAlert: Bool = false

    var luggages: [Luggage]?

    init(delete: any DeleteLuggageInputBoundary, get: any GetLuggageInputBoundary) {
        self.deleteUseCase = delete
        self.getUseCase = get
    }

    func delete(_ id: UUID) async {
        errorMessage = ""
        showSucessAlert = false
        showErrorAlert = false
        do {
            try await deleteUseCase.deleteLuggage(id)
            showSucessAlert = true
        } catch LuggageError.notFound {
            errorMessage = "Não foi possível deletar a sua bagagem."
            showErrorAlert = true
        } catch {
            errorMessage = "Ocorreu um erro inesperado ao deletar a bagagem."
            showErrorAlert = true
        }
    }

    func getAllLuggages() async -> [Luggage]? {
        do {
            return try await getUseCase.getAllLuggages()
        } catch {
            errorMessage = "Ocorreu um erro inesperado ao obter as suas bagagens."
            showErrorAlert = true
            return nil
        }
    }

    func load() async {
        do {
            luggages = try await getUseCase.getAllLuggages() ?? []
            // Não apaga a mensagem de um alerta que ainda está na tela (ex.: falha ao excluir).
            if !showErrorAlert { errorMessage = "" }
        } catch {
            luggages = []
            errorMessage = "Não foi possível carregar as bagagens."
            showSucessAlert = false
            showErrorAlert = true
        }
    }
}
