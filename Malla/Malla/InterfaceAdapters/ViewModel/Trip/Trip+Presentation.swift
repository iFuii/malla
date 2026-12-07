//
//  Trip+Presentation.swift
//  Malla
//
//  [NOVO] Formatação de texto para exibir uma `Trip`.
//  Formatar período ("12–18 dez.") é decisão de apresentação, por isso fica em Interface
//  Adapters e não na Entity `Trip` (que só conhece regras de negócio).
//

import Foundation

extension Trip {
    /// Período legível, ex.: "12–18 dez.".
    var periodText: String {
        let formatter = DateIntervalFormatter()
        formatter.dateTemplate = "dMMM"
        return formatter.string(from: date, to: endDate)
    }
}
