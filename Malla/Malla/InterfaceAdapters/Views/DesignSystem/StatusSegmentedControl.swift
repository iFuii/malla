//
//  StatusSegmentedControl.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 03/12/26.
//
//  Controle segmentado de duas opções ("A fazer" e "Feitas").
//

import SwiftUI

/// Animated two-segment control toggling between active ("A fazer") and completed ("Feitas") trips.
struct StatusSegmentedControl: View {

    /// Binding indicating whether completed trips (`true`) or upcoming trips (`false`) are active.
    @Binding var showsDone: Bool
    @Namespace private var namespace

    var body: some View {
        HStack(spacing: 0) {
            segment("A fazer", value: false)
            segment("Feitas", value: true)
        }
        .frame(height: 44)
        .background(Capsule().fill(Color.black.opacity(0.06)))
    }

    private func segment(_ title: String, value: Bool) -> some View {
        let isOn = showsDone == value

        return Button {
            withAnimation(.snappy) {
                showsDone = value
            }
        } label: {
            Text(title)
                .font(.jakarta(13, weight: .semibold))
                .foregroundStyle(isOn ? Color.white : MallaTheme.primary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background {
                    if isOn {
                        Capsule()
                            .fill(MallaTheme.secondary)
                            .matchedGeometryEffect(id: "segment", in: namespace)
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
