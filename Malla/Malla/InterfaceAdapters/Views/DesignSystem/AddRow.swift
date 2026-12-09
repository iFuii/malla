//
//  AddRow.swift
//  Malla
//

import SwiftUI

/// Pill-shaped action row displaying a leading plus icon and descriptive title.
struct AddRow: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: "plus.circle.fill")
                    .foregroundStyle(MallaTheme.add)
                    .font(.system(size: 22))
                Text(title)
                    .font(.jakarta(14))
                    .foregroundStyle(MallaTheme.titleNormal)
                Spacer()
            }
            .padding(.horizontal, MallaTheme.margin)
            .frame(minHeight: MallaTheme.rowHeight)
            .background(Capsule().fill(MallaTheme.card))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
