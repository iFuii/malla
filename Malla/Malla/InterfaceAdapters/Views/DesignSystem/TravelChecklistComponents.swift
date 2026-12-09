//
//  TravelChecklistComponents.swift
//  Malla
//
//  [NOVO] Componentes visuais do design aprovado usados em Viagens, Bagagens e Checklist:
//  BottomBar, Banner, AddRow, BagVisualCard, BagChips, EssentialsCard, ChecklistVisualRow,
//  FieldSurface e `appNavigationTitle`. Só apresentação (camada Controllers).
//
//  Responsividade (ViewThatFits / Dynamic Type):
//  - `Banner` usa `AdaptiveStack`: imagem ao lado do texto, ou empilhados se não couber.
//  - Alturas fixas de linhas e campos viraram `minHeight`, para o texto não ser cortado quando o
//    usuário aumenta a fonte do sistema.
//

import SwiftUI

struct BottomBar<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(spacing: MallaTheme.itemSpacing) { content }
            .padding(.horizontal, MallaTheme.margin)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(MallaTheme.background.opacity(0.95))
    }
}

struct Banner: View {
    let title: String
    let subtitle: String
    let imageName: String
    let color: Color
    var body: some View {
        // [ViewThatFits] imagem + texto em linha; se não couberem, em coluna.
        AdaptiveStack(spacing: 20) {
            Image(imageName).resizable().scaledToFit().frame(width: 90, height: 90)
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.serif(24)).foregroundStyle(MallaTheme.primary)
                Text(subtitle).font(.jakarta(14)).foregroundStyle(MallaTheme.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(MallaTheme.margin)
        .frame(maxWidth: .infinity, minHeight: 128, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: MallaTheme.cardRadius).fill(color))
    }
}

struct AddRow: View {
    let title: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: "plus.circle.fill").foregroundStyle(MallaTheme.add).font(.system(size: 22))
                Text(title).font(.jakarta(14)).foregroundStyle(MallaTheme.primary)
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

struct BagVisualCard: View {
    let luggage: Luggage
    var isSelected = false
    var body: some View {
        VStack(spacing: 8) {
            Image(luggage.liters.imageName).resizable().scaledToFit().frame(height: 90).padding(.top, 8)
            Text(luggage.name).font(.serif(16)).foregroundStyle(MallaTheme.primary).lineLimit(1)
            Text(luggage.liters.formattedLabel).font(.jakarta(11)).foregroundStyle(MallaTheme.textSecondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: MallaTheme.cardRadius).fill(MallaTheme.card)
            .shadow(color: .black.opacity(0.05), radius: 5))
        .overlay(RoundedRectangle(cornerRadius: MallaTheme.cardRadius)
            .stroke(isSelected ? MallaTheme.secondary : Color.clear, lineWidth: 1.5))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct BagChips: View {
    let bags: [Luggage]
    @Binding var selected: UUID?
    var onAdd: (() -> Void)? = nil
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                if let onAdd {
                    Button(action: onAdd) {
                        Image(systemName: "plus").font(.system(size: 18)).foregroundStyle(MallaTheme.secondary)
                            .frame(width: MallaTheme.fieldHeight, height: MallaTheme.fieldHeight)
                            .background(Circle().fill(MallaTheme.tertiary))
                    }
                    .buttonStyle(.plain)
                }
                ForEach(bags) { bag in
                    let isOn = bag.id == selected
                    Button { selected = bag.id } label: {
                        HStack(spacing: 10) {
                            Image(bag.liters.imageName).resizable().scaledToFit().frame(width: 28, height: 28)
                            Text(bag.name).font(.jakarta(13, weight: .semibold))
                        }
                        .foregroundStyle(isOn ? Color.white : MallaTheme.primary)
                        .padding(.horizontal, 18).frame(height: MallaTheme.fieldHeight)
                        .background(Capsule().fill(isOn ? MallaTheme.primary : MallaTheme.tertiary))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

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
                    .padding(.horizontal, MallaTheme.margin).padding(.bottom, 12)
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
                        Circle().fill(dark ? MallaTheme.primary : MallaTheme.secondary)
                        Image(systemName: "checkmark").font(.system(size: 12, weight: .heavy)).foregroundStyle(.white)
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
                Text(item.name).font(.jakarta(14)).strikethrough(item.isChecked)
                    .foregroundStyle(dark ? Color.white : MallaTheme.primary)
                if let caption {
                    Label(caption, systemImage: "info.circle")
                        .font(.jakarta(11))
                        .foregroundStyle(dark ? Color.white.opacity(0.75) : MallaTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer()
            Text("\(item.quantity)x").font(.jakarta(12))
                .foregroundStyle(dark ? .white.opacity(0.6) : MallaTheme.textSecondary)
        }
        .padding(.vertical, caption == nil ? 0 : 4)
        .frame(minHeight: MallaTheme.rowHeight)
        .background {
            GeometryReader { geometry in
                Color.clear.preference(key: ChecklistFramePreferenceKey.self,
                                       value: [item.id: geometry.frame(in: .named("checklist"))])
            }
        }
    }
}

struct ChecklistFramePreferenceKey: PreferenceKey {
    static var defaultValue: [UUID: CGRect] = [:]
    static func reduce(value: inout [UUID: CGRect], nextValue: () -> [UUID: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

struct FieldSurface: ViewModifier {
    func body(content: Content) -> some View {
        content.padding(.horizontal, 14).frame(minHeight: MallaTheme.fieldHeight)
            .background(RoundedRectangle(cornerRadius: MallaTheme.fieldRadius).fill(MallaTheme.tertiary))
    }
}

extension View {
    func appNavigationTitle(_ title: String) -> some View {
        navigationTitle(title).navigationBarTitleDisplayMode(.inline)
    }
}
