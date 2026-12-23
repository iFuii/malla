//
//  MallaSegmentedControl.swift
//  Malla
//
//  Created by Pedro Canute on 22/12/26.
//

import SwiftUI

/// A reusable animated two-segment control that supports
/// any selection type conforming to Equatable.
struct MallaSegmentedControl<Selection: Equatable>: View {

    /// Binding indicating whether completed trips (`true`) or upcoming trips (`false`) are active.
    @Binding var selection: Selection

    let first: (title: String, value: Selection)
    let second: (title: String, value: Selection)

    @Namespace private var namespace

    var body: some View {
        HStack(spacing: 0) {
            segment(first.title, value: first.value)
            segment(second.title, value: second.value)
        }
        .frame(height: 44)
        .background(Capsule().fill(MallaTheme.unselected))
    }

    private func segment(_ title: String, value: Selection) -> some View {
        let isOn = selection == value

        return Button {
            withAnimation(.snappy) {
                selection = value
            }
        } label: {
            Text(title)
                .font(.jakarta(13, weight: .semibold))
                .foregroundStyle(isOn ? Color.white : MallaTheme.titleNormal)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background {
                    if isOn {
                        Capsule()
                            .fill(MallaTheme.greenAny)
                            .matchedGeometryEffect(id: "segment", in: namespace)
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
