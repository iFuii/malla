//
//  ToggleRow.swift
//  Malla
//
//  [NOVO] Linha com interruptor (pílula branca + toggle verde), como a "Ida e volta" do design.
//  Componente genérico do Design System: só desenha e repassa o valor pelo `Binding`, sem
//  conhecer Trip, ViewModel nem Use Case.
//

import SwiftUI

struct ToggleRow: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            Text(title)
                .font(.jakarta(14))
                .foregroundStyle(MallaTheme.primary)
        }
        .tint(MallaTheme.add)
        .padding(.horizontal, MallaTheme.margin)
        .frame(minHeight: MallaTheme.rowHeight)
        .background(Capsule().fill(MallaTheme.card))
    }
}

#Preview {
    @Previewable @State var roundTrip = true
    return ToggleRow(title: "Ida e volta", isOn: $roundTrip)
        .padding()
        .background(MallaTheme.background)
}
