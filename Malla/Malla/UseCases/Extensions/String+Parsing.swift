//
//  String+Parsing.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 03/12/26.
//

extension String {
    
    /// Converts the String to a `Double`
    ///
    /// - Returns: The numeric `Double` value, or `nil` if the string cannot be parsed.
    func toDouble() -> Double? {
        return Double(self)
    }
}
