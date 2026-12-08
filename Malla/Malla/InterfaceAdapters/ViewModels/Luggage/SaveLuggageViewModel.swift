//
//  SaveLuggageViewModel.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 03/12/26.
//
import Foundation
import Observation

/// ViewModel do formulário "Nova Bagagem" / "Editar Bagagem".
/// Depende apenas dos protocolos de Input Boundary. `save()` é a entrada da View e delega para
/// `saveLuggage` / `updateLuggage`, onde a sanitização acontece.
@Observable
class SaveLuggageViewModel {

    private let update: any UpdateLuggageInputBoundary
    private let create: any CreateLuggageInputBoundary
    private let get: (any GetLuggageInputBoundary)?
    private var existingItem: Luggage?
    private let luggageID: UUID?

    var name: String
    var liters: LitersModel
    var type: LuggageType
    var occupation: String

    private(set) var state: ScreenLoadState
    var errorMessage: String = ""
    var showError: Bool = false
    var sucessMessage: String = ""
    var showSucess: Bool = false

    /// O formulário não tem campo de ocupação, mas o Use Case rejeita ocupação <= 0.
    /// Bagagem nova usa este valor; ao editar, mantém a ocupação que já existia.
    static let defaultOccupation: Double = 1.0

    init(update: any UpdateLuggageInputBoundary,
         create: any CreateLuggageInputBoundary,
         existingItem: Luggage?,
         luggageID: UUID? = nil,
         get: (any GetLuggageInputBoundary)? = nil) {
        self.update = update
        self.create = create
        self.get = get
        self.existingItem = existingItem
        self.luggageID = luggageID ?? existingItem?.id

        self.name = existingItem?.name ?? ""
        self.liters = existingItem?.liters ?? .l
        self.type = existingItem?.type ?? .rodinhas
        self.occupation = String(existingItem?.occupation ?? Self.defaultOccupation)

        // Só precisa carregar quando abre uma bagagem pelo id e ainda não tem o objeto.
        self.state = (luggageID != nil && existingItem == nil) ? .loading : .ready
    }

    /// `existingItem` define o modo; `luggageID` cobre o intervalo antes de `load()` terminar.
    var isEditing: Bool { existingItem != nil || luggageID != nil }

    var screenTitle: String {
        isEditing ? "Editar Bagagem" : "Nova Bagagem"
    }

    var isValid: Bool {
        !cleanName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var cleanName: String { name.replaceTo(by: .onlyText) }

    // MARK: Carregar / salvar (usados pela View)

    func load() async {
        guard let id = luggageID, existingItem == nil else { return }
        state = .loading
        do {
            guard let luggage = try await get?.getLuggage(id: id) else {
                state = .notFound
                return
            }
            existingItem = luggage
            name = luggage.name
            liters = luggage.liters
            type = luggage.type
            occupation = String(luggage.occupation)
            state = .ready
        } catch {
            state = .notFound
        }
    }

    /// Entrada da View: cria ou atualiza conforme o modo. Devolve `true` se salvou.
    @discardableResult
    func save() async -> Bool {
        if let id = existingItem?.id ?? luggageID {
            return await updateLuggage(id, name, liters, occupation) != nil
        }
        return await saveLuggage(name, liters, occupation) != nil
    }

    // MARK: Criar / atualizar (sanitização antes dos Use Cases)

    func saveLuggage(_ name: String, _ liters: LitersModel, _ occupation: String) async -> UUID? {
        resetAlerts()
        do {
            let correctOccupation = occupation.replaceTo(by: .onlyNumbers).toDouble() ?? 0.0
            let correctName = name.replaceTo(by: .onlyText)

            let luggage = CreateLuggageRequest(name: correctName, liters: liters,
                                               occupation: correctOccupation, type: type)
            let response = try await create.createLuggage(luggage: luggage)

            sucessMessage = "Bagagem criada com sucesso"
            showSucess = true
            return response.id
        } catch {
            show(error)
            return nil
        }
    }

    func updateLuggage(_ id: UUID, _ name: String, _ liters: LitersModel, _ occupation: String) async -> UUID? {
        resetAlerts()
        do {
            let correctOccupation = occupation.replaceTo(by: .onlyNumbers).toDouble() ?? 0.0
            let correctName = name.replaceTo(by: .onlyText)

            let luggage = UpdateLuggageRequest(id: id, name: correctName, liters: liters,
                                               occupation: correctOccupation, type: type)
            let updated = try await update.updateLuggage(luggage: luggage)

            sucessMessage = "Bagagem atualizada com sucesso"
            showSucess = true
            return updated.id
        } catch {
            show(error)
            return nil
        }
    }

    // MARK: Alertas

    private func resetAlerts() {
        errorMessage = ""
        showError = false
        sucessMessage = ""
        showSucess = false
    }

    private func show(_ error: any Error) {
        switch error {
        case LuggageError.emptyName:
            errorMessage = "Preencha o nome da sua bagagem"
        case LuggageError.emptyLitters:
            errorMessage = "Preencha a quantidade de litros da sua bagagem"
        default:
            errorMessage = "Ocorreu um erro inesperado, tente novamente"
        }
        showError = true
    }
}
