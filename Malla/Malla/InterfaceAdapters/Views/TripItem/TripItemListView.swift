//
//  TripItemListView.swift
//  Malla
//

import SwiftUI

/// Screen for managing the items stored inside a specific luggage: listing, adding,
/// updating quantity/check state, and deleting individual or selected items.
///
/// All business logic, validation, and alert translation live in ``TripItemListViewModel``;
/// this view only renders the ready state and forwards user intents.
struct TripItemListView: View {
    @State private var viewModel: TripItemListViewModel
    @State private var showingBatchDeleteConfirmation = false

    /// Creates the luggage items view.
    ///
    /// - Parameter viewModel: View model managing the luggage items and actions.
    init(viewModel: TripItemListViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        @Bindable var state = viewModel

        ScrollView {
            VStack(alignment: .leading, spacing: MallaTheme.sectionSpacing) {
                headerCard
                addItemSection

                if viewModel.isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)
                        .accessibilityLabel("Carregando itens da bagagem")
                } else if viewModel.isEmpty {
                    EmptyStateView(
                        systemName: "checklist",
                        title: "Nenhum item na bagagem",
                        message: viewModel.emptyStateMessage
                    )
                } else {
                    if !viewModel.essentials.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionLabel("Itens essenciais")
                            itemsList(viewModel.essentials)
                        }
                    }

                    if !viewModel.regularItems.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionLabel("Outros itens")
                            itemsList(viewModel.regularItems)
                        }
                    }
                }
            }
            .padding(.horizontal, MallaTheme.margin)
            .padding(.top, 12)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(MallaTheme.background.ignoresSafeArea())
        .appNavigationTitle(viewModel.luggageName)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            if !viewModel.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(viewModel.isSelectionActive ? "Limpar seleção" : "Selecionar todos") {
                        if viewModel.isSelectionActive {
                            viewModel.clearSelection()
                        } else {
                            viewModel.selectAll()
                        }
                    }
                    .font(.jakarta(13, weight: .semibold))
                    .foregroundStyle(MallaTheme.TitleGreen)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if viewModel.isSelectionActive {
                BottomBar {
                    PrimaryButton(
                        "Excluir selecionados (\(viewModel.selectedCount))",
                        isWide: true,
                        isEnabled: viewModel.canDeleteSelection
                    ) {
                        showingBatchDeleteConfirmation = true
                    }
                }
            }
        }
        .task { await viewModel.load() }
        .alert("Tudo certo", isPresented: $state.showSuccessAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(viewModel.successMessage)
        }
        .alert("Algo deu errado", isPresented: $state.showErrorAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(viewModel.errorMessage)
        }
        .alert("Excluir itens selecionados?", isPresented: $showingBatchDeleteConfirmation) {
            Button("Excluir", role: .destructive) {
                Task { await viewModel.deleteSelected() }
            }
            Button("Cancelar", role: .cancel) { }
        } message: {
            Text("Os \(viewModel.selectedCount) itens selecionados serão removidos desta bagagem.")
        }
    }

    // MARK: - Subviews

    private var headerCard: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(viewModel.luggageName)
                    .font(.serif(22))
                    .foregroundStyle(MallaTheme.DarkGreen)

                if !viewModel.luggageCapacityText.isEmpty {
                    Text("\(viewModel.luggageCapacityText) • \(viewModel.itemsSummaryText)")
                        .font(.jakarta(12))
                        .foregroundStyle(MallaTheme.DarkGreen)
                } else {
                    Text(viewModel.itemsSummaryText)
                        .font(.jakarta(12))
                        .foregroundStyle(MallaTheme.DarkGreen)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let liters = viewModel.luggage?.liters {
                Image(liters.imageName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 60, height: 60)
                    .accessibilityHidden(true)
            }
        }
        .padding(MallaTheme.margin)
        .background(RoundedRectangle(cornerRadius: MallaTheme.cardRadius).fill(MallaTheme.sage))
    }

    @ViewBuilder
    private var addItemSection: some View {
        @Bindable var state = viewModel

        VStack(alignment: .leading, spacing: 10) {
            SectionLabel("Novo item")

            HStack(spacing: 10) {
                TextField(
                    "",
                    text: $state.newItemName,
                    prompt: Text("Nome do item")
                        .foregroundColor(MallaTheme.textSecondary.opacity(0.7))
                )
                .font(.jakarta(14))
                .foregroundStyle(MallaTheme.primary)
                .submitLabel(.done)
                .onSubmit {
                    guard viewModel.canAddItem else { return }
                    Task { await viewModel.addItem() }
                }
                .modifier(FieldSurface())

                Menu {
                    Picker("Quantidade", selection: $state.newItemQuantity) {
                        ForEach(1...30, id: \.self) { Text("\($0)x").tag($0) }
                    }
                } label: {
                    QuantityGlassButtonLabel(quantity: viewModel.newItemQuantity, onDarkSurface: false)
                }
                .accessibilityLabel("Quantidade do novo item")
                .accessibilityValue("\(viewModel.newItemQuantity)x")

                Button {
                    Task { await viewModel.addItem() }
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 28))
                        .foregroundStyle(viewModel.canAddItem ? MallaTheme.add : MallaTheme.textSecondary.opacity(0.4))
                }
                .buttonStyle(.plain)
                .disabled(!viewModel.canAddItem)
                .accessibilityLabel("Adicionar item")
            }

            ToggleRow(title: "Item essencial", isOn: $state.newItemIsEssential)
        }
    }

    private func itemsList(_ list: [Items]) -> some View {
        VStack(spacing: 0) {
            ForEach(list) { item in
                itemRow(item)
                Divider().padding(.leading, 34)
            }
        }
        .padding(.horizontal, 10)
    }

    private func itemRow(_ item: Items) -> some View {
        let isSelected = viewModel.selection.contains(item.id)

        return HStack(spacing: 12) {
            Button {
                viewModel.toggleSelection(item.id)
            } label: {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(isSelected ? MallaTheme.secondary : MallaTheme.textSecondary.opacity(0.6))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isSelected ? "Desmarcar seleção de \(item.name)" : "Selecionar \(item.name)")

            Button {
                Task { await viewModel.toggleChecked(item) }
            } label: {
                Text(item.name)
                    .font(.jakarta(14))
                    .strikethrough(item.isChecked)
                    .foregroundStyle(MallaTheme.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)

            Menu {
                Picker("Quantidade", selection: Binding(
                    get: { item.quantity },
                    set: { value in Task { await viewModel.setQuantity(item.id, value) } }
                )) {
                    ForEach(1...30, id: \.self) { Text("\($0)x").tag($0) }
                }
            } label: {
                QuantityGlassButtonLabel(quantity: item.quantity, onDarkSurface: false)
            }
            .accessibilityLabel("Quantidade de \(item.name)")
            .accessibilityValue("\(item.quantity)x")

            Button {
                Task { await viewModel.delete(item.id) }
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 15))
                    .foregroundStyle(MallaTheme.remove)
                    .frame(width: 32, height: 32)
            }
            .buttonStyle(.plain)
            .disabled(viewModel.isDeleting)
            .accessibilityLabel("Remover \(item.name)")
        }
        .frame(minHeight: MallaTheme.rowHeight)
    }
}
