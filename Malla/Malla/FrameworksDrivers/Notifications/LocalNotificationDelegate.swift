//
//  LocalNotificationDelegate.swift
//  Malla
//
//  Created by Malla on 08/12/26.
//

import Foundation
@preconcurrency import UserNotifications

/// Delegate responsável por exibir notificações locais em primeiro plano e encaminhar toques
/// em alertas para a navegação do app.
nonisolated final class LocalNotificationDelegate: NSObject, UNUserNotificationCenterDelegate, Sendable {

    private let onSelectTrip: @MainActor @Sendable (UUID) -> Void

    /// Cria o delegate de notificações locais.
    ///
    /// - Parameter onSelectTrip: Callback acionado na `@MainActor` quando o usuário toca em uma
    ///   notificação vinculada a uma viagem.
    init(onSelectTrip: @escaping @MainActor @Sendable (UUID) -> Void) {
        self.onSelectTrip = onSelectTrip
        super.init()
    }

    /// Registra este delegate como o delegate ativo do `UNUserNotificationCenter.current()`.
    func register(in center: UNUserNotificationCenter = .current()) {
        center.delegate = self
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        guard let tripIDString = response.notification.request.content.userInfo[
            LocalNotificationService.UserInfoKey.tripID
        ] as? String,
        let tripID = UUID(uuidString: tripIDString) else {
            return
        }

        await onSelectTrip(tripID)
    }
}
