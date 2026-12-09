//
//  WayTypeModel.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 27/11/26.
//
import Foundation

/// Travel leg or trip direction label displayed on trip cards and checklist headers.
nonisolated enum WayTypeModel: String, CaseIterable, Sendable {
    case goWay = "Ida"
    case returnWay = "Volta"
    case roundTrip = "Ida e volta"
}
