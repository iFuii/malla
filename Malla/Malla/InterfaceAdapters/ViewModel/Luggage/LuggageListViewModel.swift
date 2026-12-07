//
//  LuggageListViewModel.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 03/12/26.
//
import Foundation
import Observation

/// ViewModel da tela "Minhas Bagagens".
///
/// [ALTERADO] Mudanças em relação à versão do Leonardo:
/// - Depende dos PROTOCOLOS (`DeleteLuggageInputBoundary`, `GetLuggageInputBoundary`) e não das
///   classes concretas. É o que o `AppViewFactory` entrega. Passar os Use Cases concretos
///   continua funcionando (eles conformam com os protocolos), então os testes não quebram.
/// - Novo: `luggage`, `errorMessage`, `load()` e `remove(_:)`, usados pela `LuggageListView`.
/// - Mantido: `delete(_:)`, `getAllLuggages()` e os alertas do Leonardo.
@Observable
class LuggageListViewModel {
    private let deleteUseCase: any DeleteLuggageInputBoundary
    private let getUseCase: any GetLuggageInputBoundary

    let sucessAlertMessage: String = "Bagagem deletada com sucesso"
    let errorAlertMessage: String = "Não foi possível deletar a sua bagagem"
    var showSucessAlert: Bool = false
    var showErrorAlert: Bool = false

    private(set) var luggage: [Luggage] = []
    private(set) var errorMessage: String?

    init(delete: any DeleteLuggageInputBoundary, get: any GetLuggageInputBoundary) {
        self.deleteUseCase = delete
        self.getUseCase = get
    }

    func delete(_ id: UUID) async throws {
        do {
            try await deleteUseCase.deleteLuggage(id)
        } catch {
            showErrorAlert = true
        }
    }

    func getAllLuggages() async throws -> [Luggage]? {
        return try await getUseCase.getAllLuggages()
    }

    /// Carrega a lista exibida na tela.
    func load() async {
        errorMessage = nil
        do {
            luggage = try await getUseCase.getAllLuggages() ?? []
        } catch {
            luggage = []
            errorMessage = "Não foi possível carregar as bagagens."
        }
    }

    /// Exclui uma bagagem (menu de contexto) e recarrega a lista.
    func remove(_ bag: Luggage) async {
        try? await delete(bag.id)
        await load()
    }
}
