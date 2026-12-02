//
//  DeleteLuggageInputBoundary.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 02/12/26.
//
import Foundation

protocol DeleteLuggageInputBoundary: Sendable {
    func deleteLuggage(_ id: UUID) async throws
    
}
