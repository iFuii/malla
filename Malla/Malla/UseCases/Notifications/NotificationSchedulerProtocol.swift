//
//  NotificationSchedulerProtocol.swift
//  Malla
//
//  Created by Malla on 08/12/26.
//

import Foundation

/// Porta da camada de Domínio/Aplicação para o agendamento e cancelamento de notificações locais.
///
/// Desacopla os casos de uso de frameworks de sistema (`UserNotifications`), permitindo que a
/// infraestrutura implemente o disparo real via `UNUserNotificationCenter` e os testes utilizem dublês.
nonisolated protocol NotificationSchedulerProtocol: Sendable {

    /// Solicita permissão de notificação local ao usuário caso o status atual ainda não esteja definido.
    ///
    /// - Returns: `true` quando o app possui autorização para agendar alertas locais; `false` caso
    ///   a permissão tenha sido negada ou não possa ser obtida.
    @discardableResult
    func requestAuthorizationIfNeeded() async -> Bool

    /// Agenda notificações locais para todos os lembretes válidos de uma viagem.
    ///
    /// Lembretes com antecedência `.none` ou data/horário já no passado são ignorados (e eventuais
    /// requisições pendentes anteriores com os mesmos identificadores são canceladas).
    ///
    /// - Parameters:
    ///   - reminders: Lista de lembretes pertencentes à viagem.
    ///   - tripDestination: Nome do destino da viagem, usado como contexto no corpo do alerta
    ///     quando o lembrete não possuir descrição personalizada.
    func scheduleNotifications(for reminders: [Reminder], tripDestination: String?) async

    /// Agenda ou re-agenda uma única notificação local para o lembrete informado.
    ///
    /// - Parameters:
    ///   - reminder: Lembrete cujos campos `date`, `time`, `title` e `offset` definem o disparo.
    ///   - tripDestination: Destino da viagem associado ao lembrete, se disponível.
    func scheduleNotification(for reminder: Reminder, tripDestination: String?) async

    /// Cancela notificações locais pendentes associadas aos identificadores de lembretes informados.
    ///
    /// - Parameter reminderIDs: Identificadores dos lembretes cujas notificações devem ser removidas.
    func cancelNotifications(for reminderIDs: [UUID]) async

    /// Cancela todas as notificações locais pendentes vinculadas a uma viagem.
    ///
    /// - Parameter tripID: Identificador único da viagem excluída ou limpa.
    func cancelAllNotifications(for tripID: UUID) async
}
