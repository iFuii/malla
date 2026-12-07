//
//  SaveLuggageViewModel.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 03/12/26.
//
import Foundation
import SwiftUI

@Observable
class SaveLuggageViewModel {
    
    private let update: UpdateLuggageUseCase
    private let create: CreateLuggageUseCase
    private var existingItem: Luggage?
    
    var name: String
    var liters: LitersModel
    var occupation: String
    
    func saveLuggage(_ name: String, _ liters: LitersModel, _ occupation: String) async throws -> UUID {
        let correctOccupation = occupation.replaceTo(by: .onlyNumbers).toDouble() ?? 0.0
        let correctName = name.replaceTo(by: .onlyText)
        
        let luggage = CreateLuggageRequest(name: correctName, liters: liters, occupation: correctOccupation)
        
        let reponse = try await create.createLuggage(luggage: luggage)
        
        return reponse.id
    }
    
    
    func updateLuggage(_ id: UUID, _ name: String, _ liters: LitersModel, _ occupation: String) async throws -> UUID {
        let correctOccupation = occupation.replaceTo(by: .onlyNumbers).toDouble() ?? 0.0
        let correctName = name.replaceTo(by: .onlyText)
        
        let luggage = UpdateLuggageRequest(id: id, name: correctName, liters: liters, occupation: correctOccupation)
        let updated = try await update.updateLuggage(luggage: luggage)
       
        return updated.id
    }
    
    
    var screenTitle: String {
        existingItem == nil ? "Nova Bagagem" : "Editar Bagagem"
    }
    
    init(update: UpdateLuggageUseCase, create: CreateLuggageUseCase, existingItem: Luggage?) {
        self.update = update
        self.create = create
        self.existingItem = existingItem
        
        self.name = existingItem?.name ?? ""
        self.liters = existingItem?.liters ?? .l
        self.occupation = existingItem.map { String($0.occupation) } ?? ""
    }
    
    
}
