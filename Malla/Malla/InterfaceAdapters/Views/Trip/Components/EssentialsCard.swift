//
//  EssentialsCard.swift
//  Malla
//

import SwiftUI

/// Collapsible card displaying essential checklist items.
///
/// An empty card shows a message instead of a disclosure button and keeps
/// the add-item action visible while editing.
struct EssentialsCard<Content: View>: View {
    @Binding var isExpanded: Bool
    let hasItems: Bool
    let isEditing: Bool
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            if hasItems {
                Button { withAnimation { isExpanded.toggle() } } label: {
                    header
                }
                .buttonStyle(.plain)
            } else {
                Label("Nenhum item essencial sugerido para esta mala.", systemImage: "info.circle")
                    .font(.jakarta(14))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, MallaTheme.margin)
                    .padding(.vertical, MallaTheme.itemSpacing)
            }

            if hasItems ? isExpanded : isEditing {
                VStack(spacing: 0) { content }
                    .padding(.horizontal, MallaTheme.margin)
                    .padding(.bottom, 12)
            }
        }
        .background(RoundedRectangle(cornerRadius: MallaTheme.cardRadius).fill(MallaTheme.greenAny))
    }

    private var header: some View {
        HStack {
            Text("Itens essenciais").font(.serif(20))
            Spacer()
            Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                .font(.system(size: 16, weight: .semibold))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, MallaTheme.margin)
        .frame(minHeight: MallaTheme.rowHeight)
        .contentShape(Rectangle())
    }
}
