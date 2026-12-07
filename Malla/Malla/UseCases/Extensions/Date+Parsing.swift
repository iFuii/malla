//
//  Date+Parsing.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 03/12/26.
//

import Foundation

extension Date {
    func toStringCleanDate() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd-MM-yyyy"
        return formatter.string(from: self)
    }
    func toStringCleanTime() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: self)
    }
}
