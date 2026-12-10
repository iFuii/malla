//
//  LuggageFormView.swift
//  Malla
//
//  [NOVO] Formulário "Nova Bagagem" / "Sua Bagagem" com o visual aprovado, ligado ao
//  `SaveLuggageViewModel` do Leonardo (nome, tipo, tamanho → criar/atualizar).
//

import SwiftUI

/// The "New Luggage" / "Edit Luggage" form: name, type and size.
///
/// State, validation and saving are handled by ``SaveLuggageViewModel``. The view shows a
/// progress indicator while an existing luggage loads, a "not found" message if it does not
/// exist, and the form otherwise. After a successful save it closes only when the user
/// confirms the success alert (pop when editing, dismiss the sheet when creating).
struct LuggageFormView: View {
    @State private var viewModel: SaveLuggageViewModel
    @Environment(Coordinator.self) private var coordinator

    init(viewModel: SaveLuggageViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        @Bindable var state = viewModel

        Group {
            switch viewModel.state {
            case .loading:
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            case .notFound:
                ContentUnavailableView("Bagagem não encontrada", systemImage: "suitcase.rolling",
                                       description: Text("Volte à lista e tente abrir a bagagem novamente."))
            case .ready:
                form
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
                    .accessibilityLabel("Fechar criação de bagagem")
                }
            }
        }
        .toolbar(.hidden, for: .tabBar)
        .task { await viewModel.load() }
        // A tela só fecha depois que o usuário confirma o alerta de sucesso.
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

    private var form: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MallaTheme.sectionSpacing) {
                section("Nome da bagagem") {
                    TextField("", text: Bindable(viewModel).name,
                              prompt: Text("Digite o nome da bagagem").foregroundColor(MallaTheme.secondaryText.opacity(0.7)))
                        .font(.jakarta(14)).foregroundStyle(MallaTheme.primary).modifier(FieldSurface())
                        // Bloqueia emojis e caracteres especiais já na digitação (só letras e espaços).
                        .onChange(of: viewModel.name) { _, newValue in
                            let cleaned = newValue.replaceTo(by: .onlyText)
                            if cleaned != newValue { viewModel.name = cleaned }
                        }
                }
                section("Tipo") {
                    Menu {
                        Picker("Tipo", selection: Bindable(viewModel).type) {
                            ForEach(LuggageType.allCases) { Text($0.rawValue).tag($0) }
                        }
                    } label: {
                        HStack {
                            Text(viewModel.type.rawValue).font(.jakarta(14)).foregroundStyle(MallaTheme.primary)
                            Spacer()
                            Image(systemName: "chevron.right").font(.system(size: 14)).foregroundStyle(.gray)
                        }
                        .modifier(FieldSurface())
                    }
                }
                section("Tamanho da bagagem") {
                    // Grade adaptativa: 2 colunas no iPhone, mais em telas largas, 1 em telas estreitas.
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                        ForEach(LitersModel.allCases, id: \.self) { size in
                            Button { viewModel.liters = size } label: { sizeCard(size, selected: viewModel.liters == size) }
                                .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(.horizontal, MallaTheme.margin).padding(.top, 28).padding(.bottom, 20)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            BottomBar {
                PrimaryButton(viewModel.submitButtonTitle, isEnabled: viewModel.canSubmit) {
                    Task { await viewModel.save() }
                }
            }
        }
    }

    private func close() {
        if viewModel.isEditing { coordinator.pop() }
        else { coordinator.dismissSheet() }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) { SectionLabel(title); content() }
    }

    private func sizeCard(_ size: LitersModel, selected: Bool) -> some View {
        VStack(spacing: 8) {
            Image(size.imageName).resizable().scaledToFit().frame(height: 90).padding(.top, 8)
            Text(size.formattedLabel).font(.jakarta(11)).foregroundStyle(MallaTheme.textSecondary)
        }
        .padding(12).frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: MallaTheme.cardRadius).fill(MallaTheme.card)
            .shadow(color: .black.opacity(0.05), radius: 5))
        .overlay(RoundedRectangle(cornerRadius: MallaTheme.cardRadius)
            .stroke(selected ? MallaTheme.secondary : Color.clear, lineWidth: 1.5))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
