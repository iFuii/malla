//
//  String+CleanText.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 03/12/26.
//
import Foundation

extension String {
    /// Defines character filtering rules for cleaning strings.
    enum FilterType: String {
        
        /// Keeps only letters (including accented characters) and spaces.
        case onlyText
        
        /// Keeps only numeric digits (`0–9`) and decimal points (`.`).
        ///
        /// Preserves the decimal point so values like `3.2` and `32` remain distinct.
        ///
        /// - Warning: If the string contains two or more dots (e.g., `"1.2.3"`), all of them will be kept, which may break numeric parsing.
        case onlyNumbers
        
        var regex: Regex<Substring> {
            switch self {
            case .onlyText:
                return /[^a-zA-ZáàâãéèêíïóôõöúçñÁÀÂÃÉÈÊÍÏÓÔÕÖÚÇÑ ]/
            case .onlyNumbers:
                return /[^0-9.]/
            }
        }
    }
    /// Removes all characters that do not match the given ``FilterType``.
    ///
    /// - Parameter type: The ``FilterType`` rule used to filter the string.
    /// - Returns: A new string containing only the allowed characters.
    func replaceTo(by type: FilterType) -> String {
        return self.replacing(type.regex, with: "")
    }
    
}
