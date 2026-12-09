//
//  KeyboardDismissal.swift
//  Malla
//

import UIKit

/// Installs a window-level tap recognizer that dismisses the software keyboard when the user taps
/// outside text inputs without interfering with navigation bars, tab bars, or search bars.
nonisolated enum KeyboardDismissal {

    @MainActor private static let handler = Handler()
    @MainActor private static weak var installedWindow: UIWindow?
    @MainActor private static weak var installedGesture: UITapGestureRecognizer?

    /// Attaches the keyboard-dismissal tap gesture to the active key window if not yet installed.
    @MainActor
    static func install() {
        guard let window = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .flatMap(\.windows)
            .first(where: \.isKeyWindow),
              installedWindow !== window else { return }

        if let existingGesture = installedGesture, let previousWindow = installedWindow {
            previousWindow.removeGestureRecognizer(existingGesture)
        }

        if let existingOnWindow = window.gestureRecognizers?.first(where: { $0.delegate === handler }) as? UITapGestureRecognizer {
            installedWindow = window
            installedGesture = existingOnWindow
            return
        }

        let tap = UITapGestureRecognizer(target: handler, action: #selector(Handler.dismiss))
        tap.cancelsTouchesInView = false
        tap.delegate = handler
        window.addGestureRecognizer(tap)
        installedWindow = window
        installedGesture = tap
    }

    @MainActor
    private final class Handler: NSObject, UIGestureRecognizerDelegate {
        @objc func dismiss() {
            UIApplication.shared.sendAction(
                #selector(UIResponder.resignFirstResponder),
                to: nil,
                from: nil,
                for: nil
            )
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            var view = touch.view
            while let current = view {
                if current is UITextField || current is UITextView { return false }
                if current is UITabBar || current is UINavigationBar || current is UISearchBar { return false }
                let name = String(describing: type(of: current))
                if name.contains("TabBar") || name.contains("SearchBar") { return false }
                view = current.superview
            }
            return true
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
        ) -> Bool {
            true
        }
    }
}
