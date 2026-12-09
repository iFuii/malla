//
//  EssentialsCard.swift
//  Malla
//

import SwiftUI

/// Collapsible card displaying essential checklist items.
///
/// When ``isExpandable`` is `false` (for example, when there are no essential items to display),
/// the card stays in its compact header-only form without a disclosure chevron.
struct EssentialsCard<Content: View>: View {
    @Binding var isExpanded: Bool
    var isExpandable: Bool = true
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            if isExpandable {
                Button { withAnimation { isExpanded.toggle() } } label: {
                    header
                }
                .buttonStyle(.plain)
            } else {
                header
            }

            if isExpandable && isExpanded {
                VStack(spacing: 0) { content }
                    .padding(.horizontal, MallaTheme.margin)
                    .padding(.bottom, 12)
            }
        }
        .background(RoundedRectangle(cornerRadius: MallaTheme.cardRadius).fill(MallaTheme.secondary))
    }

    private var header: some View {
        HStack {
            Text("Itens essenciais").font(.serif(20))
            Spacer()
            if isExpandable {
                Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                    .font(.system(size: 16, weight: .semibold))
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, MallaTheme.margin)
        .frame(minHeight: MallaTheme.rowHeight)
        .contentShape(Rectangle())
    }
}
