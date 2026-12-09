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
    private static let periodFormatter: DateIntervalFormatter = {
        let formatter = DateIntervalFormatter()
        formatter.dateTemplate = "dMMM"
        return formatter
    }()

    /// Formatted date interval string suitable for trip cards and checklist summaries (e.g. `"12–18 dez."`).
    var periodText: String {
        Self.periodFormatter.string(from: date, to: endDate)
    }
}
