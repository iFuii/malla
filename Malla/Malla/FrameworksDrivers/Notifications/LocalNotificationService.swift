//
//  LocalNotificationService.swift
//  Malla
//
//  Created by Malla on 08/12/26.
//

import Foundation
@preconcurrency import UserNotifications

/// Abstração mínima sobre `UNUserNotificationCenter` para permitir testes unitários determinísticos
/// sem depender do daemon de notificações do sistema.
nonisolated protocol UserNotificationCenterProtocol: Sendable {

    /// Retorna o status atual de autorização de notificações.
    func authorizationStatus() async -> UNAuthorizationStatus

    /// Solicita autorização ao usuário para exibir alertas, reproduzir sons e atualizar badge.
    func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool

    /// Adiciona (ou substitui) uma requisição de notificação pendente.
    func add(_ request: UNNotificationRequest) async throws

    /// Remove requisições de notificações pendentes pelos identificadores informados.
    func removePendingNotificationRequests(withIdentifiers identifiers: [String])

    /// Lista as requisições de notificação atualmente pendentes.
    func pendingNotificationRequests() async -> [UNNotificationRequest]
}

nonisolated final class SystemUserNotificationCenter: UserNotificationCenterProtocol, @unchecked Sendable {

    private let center: UNUserNotificationCenter

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool {
        try await center.requestAuthorization(options: options)
    }

    func add(_ request: UNNotificationRequest) async throws {
        try await center.add(request)
    }

    func removePendingNotificationRequests(withIdentifiers identifiers: [String]) {
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    func pendingNotificationRequests() async -> [UNNotificationRequest] {
        await center.pendingNotificationRequests()
    }
}

/// Implementação concreta de ``NotificationSchedulerProtocol`` baseada em `UserNotifications`.
///
/// Converte cada ``Reminder`` em uma requisição `UNNotificationRequest` com identificador
/// determinístico (`"malla.reminder.<UUID>"`) e gatilho `UNCalendarNotificationTrigger`, garantindo
/// que edições substituam o agendamento anterior sem duplicar alertas.
nonisolated final class LocalNotificationService: NotificationSchedulerProtocol, Sendable {

    /// Chaves de metadados gravadas em `content.userInfo`.
    enum UserInfoKey {
        static let tripID = "tripID"
        static let reminderID = "reminderID"
    }

    private let center: any UserNotificationCenterProtocol
    private let calendar: Calendar
    private let nowProvider: @Sendable () -> Date

    /// Cria uma instância do serviço de notificações locais.
    ///
    /// - Parameters:
    ///   - center: Centro de notificações utilizado (padrão: `UNUserNotificationCenter.current()`).
    ///   - calendar: Calendário usado para combinar data e hora do lembrete (padrão: `.current`).
    ///   - nowProvider: Provedor do instante atual usado na validação contra datas no passado.
    init(
        center: any UserNotificationCenterProtocol = SystemUserNotificationCenter(),
        calendar: Calendar = .current,
        nowProvider: @escaping @Sendable () -> Date = { .now }
    ) {
        self.center = center
        self.calendar = calendar
        self.nowProvider = nowProvider
    }

    /// Gera o identificador determinístico da requisição de notificação para um lembrete.
    ///
    /// - Parameter reminderID: Identificador único do ``Reminder``.
    /// - Returns: String determinística no formato `"malla.reminder.<UUID>"`.
    static func notificationIdentifier(for reminderID: UUID) -> String {
        "malla.reminder.\(reminderID.uuidString)"
    }

    /// Combina o dia de ``Reminder/date`` com o horário de ``Reminder/time`` em `DateComponents`
    /// compatíveis com `UNCalendarNotificationTrigger`.
    ///
    /// - Parameters:
    ///   - reminder: Lembrete origem da data e hora.
    ///   - calendar: Calendário utilizado para extrair os componentes.
    /// - Returns: Componentes `[.year, .month, .day, .hour, .minute]` ou `nil` se o lembrete
    ///   estiver com `offset == .none`.
    static func fireDateComponents(
        for reminder: Reminder,
        calendar: Calendar = .current
    ) -> DateComponents? {
        guard reminder.offset != TripReminderOffset.none else {
            return nil
        }

        let dayComponents = calendar.dateComponents([.year, .month, .day], from: reminder.date)
        let timeComponents = calendar.dateComponents([.hour, .minute], from: reminder.time)

        var combined = DateComponents()
        combined.year = dayComponents.year
        combined.month = dayComponents.month
        combined.day = dayComponents.day
        combined.hour = timeComponents.hour
        combined.minute = timeComponents.minute
        return combined
    }

    /// Calcula a data exata de disparo combinando ``Reminder/date`` e ``Reminder/time``.
    ///
    /// - Parameters:
    ///   - reminder: Lembrete a ser avaliado.
    ///   - calendar: Calendário utilizado para montar a `Date`.
    /// - Returns: A `Date` resultante ou `nil` caso o lembrete tenha `offset == .none` ou
    ///   componentes inválidos.
    static func fireDate(for reminder: Reminder, calendar: Calendar = .current) -> Date? {
        guard let components = fireDateComponents(for: reminder, calendar: calendar) else {
            return nil
        }
        return calendar.date(from: components)
    }

    // MARK: NotificationSchedulerProtocol

    @discardableResult
    func requestAuthorizationIfNeeded() async -> Bool {
        let status = await center.authorizationStatus()
        switch status {
        case .authorized, .provisional, .ephemeral:
            return true
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        case .denied:
            return false
        @unknown default:
            return false
        }
    }

    func scheduleNotifications(for reminders: [Reminder], tripDestination: String?) async {
        for reminder in reminders {
            await scheduleNotification(for: reminder, tripDestination: tripDestination)
        }
    }

    func scheduleNotification(for reminder: Reminder, tripDestination: String?) async {
        let identifier = Self.notificationIdentifier(for: reminder.id)

        guard let components = Self.fireDateComponents(for: reminder, calendar: calendar),
              let scheduledDate = calendar.date(from: components),
              scheduledDate > nowProvider() else {
            center.removePendingNotificationRequests(withIdentifiers: [identifier])
            return
        }

        let content = makeContent(for: reminder, tripDestination: tripDestination)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

        try? await center.add(request)
    }

    func cancelNotifications(for reminderIDs: [UUID]) async {
        guard !reminderIDs.isEmpty else { return }
        let identifiers = reminderIDs.map(Self.notificationIdentifier(for:))
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    func cancelAllNotifications(for tripID: UUID) async {
        let targetTripID = tripID.uuidString
        let pending = await center.pendingNotificationRequests()
        let matchingIdentifiers = pending.compactMap { request -> String? in
            guard let storedTripID = request.content.userInfo[UserInfoKey.tripID] as? String,
                  storedTripID == targetTripID else {
                return nil
            }
            return request.identifier
        }

        guard !matchingIdentifiers.isEmpty else { return }
        center.removePendingNotificationRequests(withIdentifiers: matchingIdentifiers)
    }

    // MARK: Conteúdo

    private func makeContent(
        for reminder: Reminder,
        tripDestination: String?
    ) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()

        let cleanTitle = reminder.title.trimmingCharacters(in: .whitespacesAndNewlines)
        content.title = cleanTitle.isEmpty ? "Lembrete de Viagem" : cleanTitle

        let cleanDescription = reminder.reminderDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanDestination = tripDestination?.trimmingCharacters(in: .whitespacesAndNewlines)

        if !cleanDescription.isEmpty {
            content.body = cleanDescription
        } else if let cleanDestination, !cleanDestination.isEmpty {
            content.body = "Prepare-se para sua viagem para \(cleanDestination)!"
        } else {
            content.body = "Você tem um lembrete de viagem programado."
        }

        content.sound = .default
        content.userInfo = [
            UserInfoKey.tripID: reminder.tripID.uuidString,
            UserInfoKey.reminderID: reminder.id.uuidString
        ]
        return content
    }
}
