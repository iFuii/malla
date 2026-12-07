//
//  String+CleanText.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 03/12/26.
//
import Foundation
extension String {
    enum FilterType: String {
        case onlyText
        case onlyNumbers
        
        var regex: Regex<Substring> {
            switch self {
            case .onlyText:
                return /[^a-zA-ZáàâãéèêíïóôõöúçñÁÀÂÃÉÈÊÍÏÓÔÕÖÚÇÑ ]/
            case .onlyNumbers:
                return /[^0-9]/
            }
        }
    }
    
    func replaceTo(by type: FilterType) -> String {
        return self.replacing(type.regex, with: "")
    }
    
}
