//
//  TripLuggageFormView.swift
//  Malla
//

import SwiftUI

/// Screen for creating, editing, and deleting a luggage assigned to a trip.
///
/// All state, validation, alerts, and persistence are owned by ``TripLuggageViewModel``;
/// this view only renders the ready state and forwards navigation actions to ``Coordinator``.
struct TripLuggageFormView: View {
    @State private var viewModel: TripLuggageViewModel
    @Environment(Coordinator.self) private var coordinator
    @State private var showingDeleteConfirmation = false

    /// Creates the trip luggage form view.
    ///
    /// - Parameter viewModel: View model managing the trip luggage state and actions.
    init(viewModel: TripLuggageViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        @Bindable var state = viewModel

        Group {
            switch viewModel.state {
            case .loading:
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityLabel("Carregando bagagem da viagem")
            case .notFound:
                ContentUnavailableView(
                    "Bagagem da viagem não encontrada",
                    systemImage: "suitcase.rolling",
                    description: Text("Volte à viagem e tente abrir a bagagem novamente.")
                )
            case .ready:
                form.disabled(viewModel.showSuccessAlert)
            }
        }
        .background(MallaTheme.background.ignoresSafeArea())
        .appNavigationTitle(viewModel.screenTitle)
        .toolbar {
            if !viewModel.isEditing {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        coordinator.dismissSheet()
                    } label: {
                        Image(systemName: "xmark")
                            .foregroundStyle(MallaTheme.primary)
                    }
                    .accessibilityLabel("Fechar bagagem da viagem")
                }
            }
        }
        .toolbar(.hidden, for: .tabBar)
        .task { await viewModel.load() }
        .luggageSuccessAlert(isPresented: $state.showSuccessAlert, message: viewModel.successMessage,
                             automatic: coordinator.sheet != nil || viewModel.tripLuggage == nil, onDismiss: close)
        .alert(viewModel.errorAlertTitle, isPresented: $state.showErrorAlert) {
            Button("OK") { }
        } message: {
            Text(viewModel.errorMessage)
        }
        .alert("Excluir bagagem da viagem?", isPresented: $showingDeleteConfirmation) {
            Button("Excluir", role: .destructive) {
                Task { await viewModel.delete() }
            }
            Button("Cancelar", role: .cancel) { }
        } message: {
            Text("Esta bagagem e os itens vinculados a ela serão removidos desta viagem.")
        }
    }

    // MARK: Form

    @ViewBuilder
    private var form: some View {
        @Bindable var state = viewModel

        ScrollView {
            VStack(alignment: .leading, spacing: MallaTheme.sectionSpacing) {
                section("Nome da bagagem") {
                    TextField(
                        "",
                        text: $state.name,
                        prompt: Text("Digite o nome da bagagem")
                            .foregroundColor(MallaTheme.DarkGreen.opacity(0.7))
                    )
                    .font(.jakarta(14))
                    .foregroundStyle(MallaTheme.primary)
                    .modifier(FieldSurface(isError: viewModel.hasNameError))

                    if let nameError = viewModel.nameErrorMessage {
                        Text(nameError)
                            .font(.jakarta(12))
                            .foregroundStyle(.red)
                    }
                }

                section("Tamanho da bagagem • \(viewModel.litersSummaryText)") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                        ForEach(LitersModel.allCases, id: \.self) { size in
                            Button {
                                viewModel.litersTotal = size
                            } label: {
                                sizeCard(size, selected: viewModel.litersTotal == size)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

               /* section("Itens da bagagem • \(viewModel.itemsCountText)") {
                    HStack(spacing: 10) {
                        TextField(
                            "",
                            text: $state.newItemName,
                            prompt: Text("Adicionar item")
                                .foregroundColor(MallaTheme.textSecondary.opacity(0.7))
                        )
                        .font(.jakarta(14))
                        .foregroundStyle(MallaTheme.primary)
                        .submitLabel(.done)
                        .onSubmit { viewModel.commitNewItem() }
                        .modifier(FieldSurface())

                        Button {
                            viewModel.commitNewItem()
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 28))
                                .foregroundStyle(viewModel.canAddItem ? MallaTheme.add : MallaTheme.textSecondary.opacity(0.4))
                        }
                        .buttonStyle(.plain)
                        .disabled(!viewModel.canAddItem)
                        .accessibilityLabel("Adicionar item à bagagem")
                    }
                    

                    if viewModel.isEmptyItems {
                        Text(viewModel.emptyItemsMessage)
                            .font(.jakarta(12))
                            .foregroundStyle(MallaTheme.textSecondary)
                            .padding(.top, 4)
                    } else {
                        VStack(spacing: 0) {
                            ForEach(viewModel.items, id: \.id) { item in
                                HStack(spacing: 12) {
                                    Button {
                                        viewModel.removeItem(id: item.id)
                                    } label: {
                                        Image(systemName: "minus.circle.fill")
                                            .font(.system(size: 22))
                                            .foregroundStyle(MallaTheme.remove)
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Remover \(item.name)")

                                    Text(item.name)
                                        .font(.jakarta(14))
                                        .foregroundStyle(MallaTheme.primary)

                                    Spacer()

                                    Text("\(item.quantity)x")
                                        .font(.jakarta(12))
                                        .foregroundStyle(MallaTheme.textSecondary)
                                }
                                .frame(minHeight: MallaTheme.rowHeight)

                                Divider().padding(.leading, 34)
                            }
                        }
                        .padding(.horizontal, 10)
                    }
                }*/
            }
            .padding(.horizontal, MallaTheme.margin)
            .padding(.top, 24)
            .padding(.bottom, 20)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            BottomBar {
                PrimaryButton(viewModel.submitButtonTitle, isWide: true, isEnabled: viewModel.canSubmit) {
                    Task { await viewModel.save() }
                }
                if viewModel.isEditing {
                    PrimaryButton(
                        "Excluir Bagagem",
                        style: .secondary,
                        isWide: true,
                        isEnabled: viewModel.canDelete,
                        disabledColor: MallaTheme.unselected,
                        tint: MallaTheme.danger,
                        titleColor: .white
                    ) {
                        showingDeleteConfirmation = true
                    }
                }
            }
        }
    }

    // MARK: Navigation & Layout Helpers

    private func close() {
        if coordinator.sheet != nil {
            coordinator.dismissSheet()
        } else {
            coordinator.pop()
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(title)
            content()
        }
    }

    private func sizeCard(_ size: LitersModel, selected: Bool) -> some View {
        VStack(spacing: 8) {
            Image(size.imageName)
                .resizable()
                .scaledToFit()
                .frame(height: 90)
                .padding(.top, 8)
            Text(size.formattedLabel)
                .font(.jakarta(11))
                .foregroundStyle(MallaTheme.textSecondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: MallaTheme.cardRadius)
                .fill(MallaTheme.card)
                .shadow(color: .black.opacity(0.05), radius: 5)
        )
        .overlay(
            RoundedRectangle(cornerRadius: MallaTheme.cardRadius)
                .stroke(selected ? MallaTheme.secondary : Color.clear, lineWidth: 1.5)
        )
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
