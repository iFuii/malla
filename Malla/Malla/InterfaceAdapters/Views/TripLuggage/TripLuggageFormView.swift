//
//  TripLuggageFormView.swift
//  Malla
//
//

import SwiftUI
import UIKit

/// Screen for creating, editing, and deleting a luggage assigned to a trip.
///
/// All state, character validation, alerts, and persistence are owned by ``TripLuggageViewModel``;
/// this view renders ready-to-display state, inline validation feedback, native haptic feedback on
/// invalid save attempts, and accessibility semantics, forwarding navigation actions to
/// ``Coordinator``.
struct TripLuggageFormView: View {
    private static let nameFieldAnchorID = "tripLuggageNameFieldAnchor"

    private enum FocusField: Hashable {
        case name
        case newItem
    }

    @State private var viewModel: TripLuggageViewModel
    @Environment(Coordinator.self) private var coordinator
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showingDeleteConfirmation = false
    @FocusState private var focusedField: FocusField?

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
                form
            }
        }
        .background(MallaTheme.background.ignoresSafeArea())
        .appNavigationTitle(viewModel.screenTitle)
        .toolbar {
            if !viewModel.isEditing {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        coordinator.dismissSheet()
                    } label: {
                        Image(systemName: "xmark")
                            .foregroundStyle(MallaTheme.titleNormal)
                    }
                    .accessibilityLabel("Fechar bagagem da viagem")
                }
            }

            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("OK") {
                    focusedField = nil
                }
                .font(.callout.weight(.semibold))
                .foregroundStyle(MallaTheme.titleNormal)
            }
        }
        .toolbar(.hidden, for: .tabBar)
        .sensoryFeedback(.error, trigger: viewModel.validationErrorTrigger)
        .onChange(of: viewModel.nameErrorMessage) { _, newError in
            announceValidationError(newError)
        }
        .onChange(of: viewModel.validationErrorTrigger) { _, _ in
            announceValidationError(viewModel.nameErrorMessage)
        }
        .task { await viewModel.load() }
        .alert("Tudo certo", isPresented: $state.showSuccessAlert) {
            Button("OK") { close() }
        } message: {
            Text(viewModel.successMessage)
        }
        .alert("Algo deu errado", isPresented: $state.showErrorAlert) {
            Button("OK", role: .cancel) { }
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

        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: MallaTheme.sectionSpacing) {
                    section("Nome da bagagem") {
                        VStack(alignment: .leading, spacing: 6) {
                            TextField(
                                "",
                                text: $state.name,
                                prompt: Text("Digite o nome da bagagem")
                                    .foregroundColor(MallaTheme.DarkGreen.opacity(0.6))
                            )
                            .font(.jakarta(14))
                            .foregroundStyle(MallaTheme.DarkGreen)
                            .textInputAutocapitalization(.sentences)
                            .submitLabel(.done)
                            .focused($focusedField, equals: .name)
                            .onSubmit {
                                handleNameSubmit(scrollProxy: proxy)
                            }
                            .modifier(FieldSurface(isError: viewModel.hasNameError))
                            .accessibilityLabel("Nome da bagagem")
                            .accessibilityHint(
                                viewModel.nameErrorMessage ?? "Use apenas letras, números e espaços."
                            )

                            if let errorMessage = viewModel.nameErrorMessage {
                                FieldValidationMessage(errorMessage)
                                    .transition(
                                        reduceMotion
                                            ? .opacity
                                            : .opacity.combined(with: .move(edge: .top))
                                    )
                            }
                        }
                        .animation(
                            reduceMotion ? nil : .snappy(duration: 0.25),
                            value: viewModel.nameErrorMessage
                        )
                    }
                    .id(Self.nameFieldAnchorID)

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

                    section("Itens da bagagem • \(viewModel.itemsCountText)") {
                        HStack(spacing: 10) {
                            TextField(
                                "",
                                text: $state.newItemName,
                                prompt: Text("Adicionar item")
                                    .foregroundColor(MallaTheme.DarkGreen.opacity(0.6))
                            )
                            .font(.jakarta(14))
                            .foregroundStyle(MallaTheme.DarkGreen)
                            .textInputAutocapitalization(.sentences)
                            .submitLabel(.done)
                            .focused($focusedField, equals: .newItem)
                            .onSubmit { viewModel.commitNewItem() }
                            .modifier(FieldSurface())
                            .accessibilityLabel("Novo item da bagagem")

                            Button {
                                viewModel.commitNewItem()
                            } label: {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 28))
                                    .foregroundStyle(
                                        viewModel.canAddItem
                                            ? MallaTheme.add
                                            : MallaTheme.textSecondary.opacity(0.4)
                                    )
                                    .frame(minWidth: 44, minHeight: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .disabled(!viewModel.canAddItem)
                            .accessibilityLabel("Adicionar item à bagagem")
                        }

                        if viewModel.isEmptyItems {
                            Text(viewModel.emptyItemsMessage)
                                .font(.footnote)
                                .foregroundStyle(MallaTheme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.top, 4)
                        } else {
                            VStack(spacing: 0) {
                                ForEach(viewModel.items, id: \.id) { item in
                                    HStack(spacing: 8) {
                                        Button {
                                            viewModel.removeItem(id: item.id)
                                        } label: {
                                            Image(systemName: "minus.circle.fill")
                                                .font(.system(size: 22))
                                                .foregroundStyle(MallaTheme.remove)
                                                .frame(minWidth: 44, minHeight: 44)
                                                .contentShape(Rectangle())
                                        }
                                        .buttonStyle(.plain)
                                        .accessibilityLabel("Remover \(item.name)")

                                        Text(item.name)
                                            .font(.jakarta(14))
                                            .foregroundStyle(MallaTheme.titleNormal)

                                        Spacer()

                                        Text("\(item.quantity)x")
                                            .font(.jakarta(12))
                                            .foregroundStyle(MallaTheme.textSecondary)
                                    }
                                    .frame(minHeight: MallaTheme.rowHeight)

                                    Divider().padding(.leading, 44)
                                }
                            }
                            .padding(.horizontal, 4)
                        }
                    }
                }
                .padding(.horizontal, MallaTheme.margin)
                .padding(.top, 24)
                .padding(.bottom, 20)
            }
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom) {
                BottomBar {
                    PrimaryButton(
                        viewModel.submitButtonTitle,
                        isWide: true,
                        isEnabled: viewModel.canSubmit,
                        onDisabledTap: viewModel.hasNameError
                            ? { handleInvalidSaveAttempt(scrollProxy: proxy) }
                            : nil
                    ) {
                        focusedField = nil
                        Task { await viewModel.save() }
                    }
                    .accessibilityHint(viewModel.nameErrorMessage ?? "")

                    if viewModel.isEditing {
                        PrimaryButton(
                            "Excluir Bagagem",
                            style: .secondary,
                            isWide: true,
                            isEnabled: viewModel.canDelete
                        ) {
                            focusedField = nil
                            showingDeleteConfirmation = true
                        }
                    }
                }
            }
        }
    }

    // MARK: Actions & Accessibility

    private func handleNameSubmit(scrollProxy: ScrollViewProxy) {
        if viewModel.hasNameError {
            handleInvalidSaveAttempt(scrollProxy: scrollProxy)
        } else {
            focusedField = nil
        }
    }

    private func handleInvalidSaveAttempt(scrollProxy: ScrollViewProxy) {
        focusedField = .name
        if reduceMotion {
            scrollProxy.scrollTo(Self.nameFieldAnchorID, anchor: .top)
        } else {
            withAnimation(.snappy(duration: 0.25)) {
                scrollProxy.scrollTo(Self.nameFieldAnchorID, anchor: .top)
            }
        }
        Task { await viewModel.save() }
    }

    private func announceValidationError(_ message: String?) {
        guard let message else { return }
        UIAccessibility.post(notification: .announcement, argument: message)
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
                .accessibilityHidden(true)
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
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Tamanho \(size.formattedLabel)")
        .accessibilityHint("Toque duas vezes para selecionar este tamanho.")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
