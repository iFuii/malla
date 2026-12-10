//
//  LuggageFormView.swift
//  Malla
//
//

import SwiftUI
import UIKit

/// Form screen for creating a new luggage or editing an existing one (name, type, and size).
///
/// All state, character validation, and persistence live in ``SaveLuggageViewModel``. This view
/// renders ready-to-display state, inline validation feedback, native haptic feedback on invalid
/// save attempts, and accessibility semantics, forwarding navigation to ``Coordinator``.
struct LuggageFormView: View {
    private static let nameFieldAnchorID = "luggageNameFieldAnchor"

    @State private var viewModel: SaveLuggageViewModel
    @Environment(Coordinator.self) private var coordinator
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var isNameFieldFocused: Bool

    /// Creates the luggage form view.
    ///
    /// - Parameter viewModel: View model owning form fields, validation state, and persistence.
    init(viewModel: SaveLuggageViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        @Bindable var state = viewModel

        Group {
            switch viewModel.state {
            case .loading:
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityLabel("Carregando bagagem")
            case .notFound:
                ContentUnavailableView(
                    "Bagagem não encontrada",
                    systemImage: "suitcase.rolling",
                    description: Text("Volte à lista e tente abrir a bagagem novamente.")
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
                    .accessibilityLabel("Fechar criação de bagagem")
                }
            }

            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("OK") {
                    isNameFieldFocused = false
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
        .alert("Tudo certo", isPresented: $state.showSuccess) {
            Button("OK") { close() }
        } message: {
            Text(viewModel.successMessage)
        }
        .alert("Algo deu errado", isPresented: $state.showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(viewModel.errorMessage)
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
                            .focused($isNameFieldFocused)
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

                    section("Tipo") {
                        Menu {
                            Picker("Tipo", selection: $state.type) {
                                ForEach(LuggageType.allCases) { Text($0.rawValue).tag($0) }
                            }
                        } label: {
                            HStack {
                                Text(viewModel.type.rawValue)
                                    .font(.jakarta(14))
                                    .foregroundStyle(MallaTheme.DarkGreen)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(MallaTheme.DarkGreen.opacity(0.7))
                                    .accessibilityHidden(true)
                            }
                            .modifier(FieldSurface())
                        }
                        .accessibilityLabel("Tipo de bagagem")
                        .accessibilityValue(viewModel.type.rawValue)
                        .accessibilityHint("Toque duas vezes para escolher o tipo de bagagem.")
                    }

                    section("Tamanho da bagagem") {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                            ForEach(LitersModel.allCases, id: \.self) { size in
                                Button {
                                    viewModel.liters = size
                                } label: {
                                    sizeCard(size, selected: viewModel.liters == size)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(.horizontal, MallaTheme.margin)
                .padding(.top, 28)
                .padding(.bottom, 20)
            }
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom) {
                BottomBar {
                    PrimaryButton(
                        viewModel.submitButtonTitle,
                        isEnabled: viewModel.canSubmit,
                        onDisabledTap: viewModel.hasNameError
                            ? { handleInvalidSaveAttempt(scrollProxy: proxy) }
                            : nil
                    ) {
                        isNameFieldFocused = false
                        Task { await viewModel.save() }
                    }
                    .accessibilityHint(viewModel.nameErrorMessage ?? "")
                }
            }
        }
    }

    // MARK: Actions & Accessibility

    private func handleNameSubmit(scrollProxy: ScrollViewProxy) {
        if viewModel.hasNameError {
            handleInvalidSaveAttempt(scrollProxy: scrollProxy)
        } else {
            isNameFieldFocused = false
        }
    }

    private func handleInvalidSaveAttempt(scrollProxy: ScrollViewProxy) {
        isNameFieldFocused = true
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
        if viewModel.isEditing {
            coordinator.pop()
        } else {
            coordinator.dismissSheet()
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
