//
//  ChecklistVisualRow.swift
//  Malla
//

import SwiftUI

/// Interactive checklist row supporting tap-to-toggle, drag-to-check gesture tracking, and optional
/// informational captions beneath custom items.
struct ChecklistVisualRow: View {
    let item: Items
    let dark: Bool
    /// Optional informational caption displayed beneath the item name (for example, on custom items).
    var caption: String? = nil
    let onToggle: () -> Void
    var onDragChanged: ((CGPoint) -> Void)? = nil
    var onDragEnded: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                ZStack {
                    if item.isChecked {
                        Circle().fill(dark ? MallaTheme.DarkGreen : MallaTheme.secondary)
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .heavy))
                            .foregroundStyle(.white)
                    } else {
                        Circle().strokeBorder(dark ? .white.opacity(0.9) : .gray.opacity(0.6), lineWidth: 1.5)
                    }
                }
                .frame(width: 24, height: 24)
            }
            .frame(width: 32, height: 44)
            .contentShape(Rectangle())
            .onTapGesture(perform: onToggle)
            .simultaneousGesture(
                DragGesture(minimumDistance: 10, coordinateSpace: .named("checklist"))
                    .onChanged { onDragChanged?($0.location) }
                    .onEnded { _ in onDragEnded?() }
            )
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.jakarta(14))
                    .strikethrough(item.isChecked)
                    .foregroundStyle(dark ? Color.white : MallaTheme.primary)
                if let caption {
                    Label(caption, systemImage: "info.circle")
                        .font(.jakarta(11))
                        .foregroundStyle(dark ? Color.white.opacity(0.75) : MallaTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer()
            Text("\(item.quantity)x")
                .font(.jakarta(12))
                .foregroundStyle(dark ? .white.opacity(0.6) : MallaTheme.textSecondary)
        }
        .padding(.vertical, caption == nil ? 0 : 4)
        .frame(minHeight: MallaTheme.rowHeight)
        .background {
            GeometryReader { geometry in
                Color.clear.preference(
                    key: ChecklistFramePreferenceKey.self,
                    value: [item.id: geometry.frame(in: .named("checklist"))]
                )
            }
        }
    }
}

/// Preference key reporting each checklist row's frame within the `"checklist"` coordinate space
/// so drag gestures can check multiple rows in a single sweep.
struct ChecklistFramePreferenceKey: PreferenceKey {
    static var defaultValue: [UUID: CGRect] = [:]

    static func reduce(value: inout [UUID: CGRect], nextValue: () -> [UUID: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}
