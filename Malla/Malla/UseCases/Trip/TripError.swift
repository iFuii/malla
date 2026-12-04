//
//  TripError.swift
//  Malla
//
//  Created by Julio Sampaio on 03/12/26.
//

import Foundation

enum TripError: Error, Sendable, Equatable {
    case emptyName
    case notFound
    case dateNotAllowed
}
