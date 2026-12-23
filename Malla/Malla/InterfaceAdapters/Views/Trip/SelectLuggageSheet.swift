//
//  SelectLuggageSheet.swift
//  Malla
//
//  [NOVO] Sheet "Selecionar Bagagem" (usado em Planejar Viagem e no Checklist).
//  Componente de apresentação puro: recebe a lista pronta e devolve os ids escolhidos.
//

import SwiftUI

/// Modal sheet allowing users to pick one or more registered ``Luggage`` items for a trip.
struct SelectLuggageSheet: View {
    let luggage: [Luggage]
    let initialSelection: [UUID]
    let onConfirm: ([UUID]) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var selection: [UUID]

    /// Creates the luggage selection sheet.
    ///
    /// - Parameters:
    ///   - luggage: Available luggage options to display.
    ///   - initialSelection: Identifiers initially marked as selected.
    ///   - onConfirm: Callback invoked with the confirmed luggage identifiers.
    init(luggage: [Luggage], initialSelection: [UUID], onConfirm: @escaping ([UUID]) -> Void) {
        self.luggage = luggage
        self.initialSelection = initialSelection
        self.onConfirm = onConfirm
        _selection = State(initialValue: initialSelection)
    }

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Button { dismiss() } label: { CircleIconButton(systemName: "xmark") }
                    .accessibilityLabel("Fechar")
                Spacer()
                Text("Selecionar Bagagem").font(.jakarta(16, weight: .semibold)).foregroundStyle(MallaTheme.primary)
                    .lineLimit(1).minimumScaleFactor(0.8)
                Spacer()
                Button { onConfirm(selection); dismiss() } label: {
                    Image(systemName: "checkmark").font(.system(size: 17, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 44, height: 44).glassSurface(in: Circle(), tint: MallaTheme.secondary)
                }
                .accessibilityLabel("Confirmar seleção")
            }
            ScrollView {
                VStack(alignment: .leading, spacing: MallaTheme.itemSpacing) {
                    Text("Selecione as bagagens que você pretende levar nessa viagem.")
                        .font(.jakarta(12)).foregroundStyle(MallaTheme.textSecondary)
                    SectionLabel("Suas Bagagens").padding(.top, 8)
                    if luggage.isEmpty {
                        EmptyStateView(systemName: "suitcase.rolling", title: "Nenhuma bagagem cadastrada",
                                       message: "Feche esta janela e crie uma bagagem para selecioná-la.")
                    }
                    ForEach(luggage) { bag in
                        let selected = selection.contains(bag.id)
                        Button {
                            if selected { selection.removeAll { $0 == bag.id } }
                            else { selection.append(bag.id) }
                        } label: {
                            HStack(spacing: 12) {
                                Image(bag.liters.imageName).resizable().scaledToFit().frame(width: 32, height: 32)
                                Text(bag.name).font(.jakarta(15)).foregroundStyle(MallaTheme.textSecondary).lineLimit(1)
                                Spacer()
                                Text(bag.liters.rawValue).font(.jakarta(11)).foregroundStyle(MallaTheme.textSecondary)
                                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 18))
                                    .foregroundStyle(selected ? MallaTheme.TitleGreen : MallaTheme.textSecondary)
                                    .accessibilityHidden(true)
                            }
                            .padding(.horizontal, MallaTheme.margin).frame(minHeight: MallaTheme.rowHeight)
                            .background(Capsule().fill(MallaTheme.card))
                            .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)
        }
        .padding(.horizontal, MallaTheme.margin).padding(.top, 24)
        .background(MallaTheme.background.ignoresSafeArea())
    }
}
