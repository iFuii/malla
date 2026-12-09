//
//  LocalNotificationDelegate.swift
//  Malla
//
//  Created by Malla on 08/12/26.
//

import Foundation
@preconcurrency import UserNotifications

/// Delegate responsible for displaying foreground local notifications and forwarding tapped
/// alerts into app navigation.
nonisolated final class LocalNotificationDelegate: NSObject, UNUserNotificationCenterDelegate, Sendable {

    private let onSelectTrip: @MainActor @Sendable (UUID) -> Void

    /// Creates the local notification delegate.
    ///
    /// - Parameter onSelectTrip: Main-actor callback invoked when the user taps a notification
    ///   linked to a trip.
    init(onSelectTrip: @escaping @MainActor @Sendable (UUID) -> Void) {
        self.onSelectTrip = onSelectTrip
        super.init()
    }

    /// Registers this instance as the active delegate of `UNUserNotificationCenter`.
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
