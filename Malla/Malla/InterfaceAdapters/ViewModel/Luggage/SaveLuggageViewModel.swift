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
    private let existingItem: Luggage?
    
    @State var name: String
    @State var liter: LitersModel
    @State var occupation: String
    
    func saveLuggage(_ name: String, _ liter: LitersModel, _ occupation: String) async throws {
        let correctOccupation = occupation.replaceTo(by: .onlyNumbers).toDouble() ?? 0.0
        let correctName = name.replaceTo(by: .onlyText)
        
        let luggage = CreateLuggageRequest(name: correctName, liters: liter, occupation: correctOccupation)
        
        _ = try await create.createLuggage(luggage: luggage)
    }
    
    
    func updateLuggage(_ id: UUID, _ name: String, _ liter: LitersModel, _ occupation: String) async throws{
        let correctOccupation = occupation.replaceTo(by: .onlyNumbers).toDouble() ?? 0.0
        let correctName = name.replaceTo(by: .onlyText)
        
        let luggage = UpdateLuggageRequest(id: id, name: correctName, liters: liter, occupation: correctOccupation)
        
        _ = try await update.updateLuggage(luggage: luggage)
    }
    
    
    var screenTitle: String {
        existingItem == nil ? "Nova Bagagem" : "Editar Bagagem"
    }
    
    init(update: UpdateLuggageUseCase, create: CreateLuggageUseCase, existingItem: Luggage?) {
        self.update = update
        self.create = create
        self.existingItem = existingItem
    }
    
    
}
