//
//  Trip.swift
//  Malla
//
//  Created by Julio Sampaio on 27/11/26.
//

import Foundation

// TODO: passa o ID como parametro nos use cases
/// Viagem do usuário (camada **Entities**: só `Foundation`, sem SwiftUI/SwiftData).
///
/// [ALTERADO] Base do Júlio mantida (mesmos campos e mesma ordem de parâmetros).
/// O que mudou e por quê:
/// - `id` agora pode ser informado no `init` (default `UUID()`).
///   CORREÇÃO: antes o `init` SEMPRE gerava um id novo, então o repositório devolvia, a cada
///   `get()`, viagens com ids diferentes das gravadas — impossível abrir/editar/excluir.
/// - Campos `let` viraram `var` (exceto `id`) para a edição de viagem e o checklist alterarem a
///   entidade sem recriá-la.
/// - Novos campos com valor padrão (`luggageIDs`, `reminders`, `items`, `returnItems`,
///   `isReturnCompleted`) para suportar o fluxo Planejar Viagem → Checklist. Como têm default,
///   todo código existente que chama `Trip(name:...)` continua compilando.
/// - `ufPicture` (decisão do Júlio) continua sendo a fonte da foto do card: o ViewModel grava
///   nele o estado de destino escolhido.
nonisolated struct Trip: Identifiable, Equatable, Sendable {
    let id: UUID
    var name: String
    var date: Date
    var ufPicture: UFModel
    var type: TripType
    var duration: Int
    var recurrence: RecurrenceModel?
    var ufOrigin: UFModel
    var ufDestination: UFModel
    var origin: String
    var destination: String

    // [NOVO] IDs das bagagens (Luggage) escolhidas para esta viagem.
    var luggageIDs: [UUID]
    // [NOVO] Lembretes do formulário (viajam junto da viagem no mesmo save).
    var reminders: [Reminder]
    // [NOVO] Checklist de ida (ativo até o usuário concluir a mala de ida).
    var items: [ChecklistItem]
    // [NOVO] Checklist de volta; `nil` enquanto a lista de ida ainda está aberta.
    var returnItems: [ChecklistItem]?
    // [NOVO] Marca a viagem como concluída (aba "Concluídas").
    var isReturnCompleted: Bool
    // [NOVO] `true` = ida e volta; `false` = somente ida (toggle "Ida e volta" do formulário).
    // O padrão é `true` porque todas as viagens criadas antes deste campo tinham ida e volta.
    var isRoundTrip: Bool

    init(
        id: UUID = UUID(),
        name: String,
        date: Date,
        ufPicture: UFModel,
        type: TripType,
        duration: Int,
        recurrence: RecurrenceModel? = nil,
        ufOrigin: UFModel,
        ufDestination: UFModel,
        origin: String,
        destination: String,
        luggageIDs: [UUID] = [],
        reminders: [Reminder] = [],
        items: [ChecklistItem] = [],
        returnItems: [ChecklistItem]? = nil,
        isReturnCompleted: Bool = false,
        isRoundTrip: Bool = true
    ) {
        self.id = id
        self.name = name
        self.date = date
        self.ufPicture = ufPicture
        self.type = type
        self.duration = duration
        self.recurrence = recurrence
        self.ufOrigin = ufOrigin
        self.ufDestination = ufDestination
        self.origin = origin
        self.destination = destination
        self.luggageIDs = luggageIDs
        self.reminders = reminders
        self.items = items
        self.returnItems = returnItems
        self.isReturnCompleted = isReturnCompleted
        self.isRoundTrip = isRoundTrip
    }

    // MARK: Regras de negócio da viagem

    /// Perna atual da viagem: ida enquanto não existe lista de volta.
    /// Reaproveita o `WayTypeModel` do Leonardo.
    var leg: WayTypeModel { returnItems == nil ? .goWay : .returnWay }

    /// [NOVO] Tipo da viagem exibido no card: "Ida" ou "Ida e volta".
    /// (Diferente de `leg`, que indica em qual lista do checklist o usuário está.)
    var way: WayTypeModel { isRoundTrip ? .roundTrip : .goWay }

    /// Lista que o usuário está marcando agora (volta, se já existir; senão ida).
    var activeItems: [ChecklistItem] {
        get { returnItems ?? items }
        set {
            if returnItems == nil { items = newValue }
            else { returnItems = newValue }
        }
    }

    /// Fecha a lista de ida e cria a de volta com todos os itens desmarcados.
    mutating func closeOutboundList() {
        guard returnItems == nil else { return }
        returnItems = items.map { item in
            var copy = item
            copy.isChecked = false
            return copy
        }
    }

    var endDate: Date {
        Calendar.current.date(byAdding: .day, value: max(duration - 1, 0), to: date) ?? date
    }

    var nights: Int { max(duration - 1, 0) }
}
