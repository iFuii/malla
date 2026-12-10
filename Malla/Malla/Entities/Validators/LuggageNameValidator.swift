//
//  LuggageNameValidator.swift
//  Malla
//

import Foundation

/// Central domain validator for luggage names shared across use cases and view models.
///
/// A valid luggage name is non-empty after trimming leading and trailing whitespace and contains
/// only letters (including Portuguese accents and cedilla), ASCII digits (`0–9`), and spaces.
/// Emojis (including composite ZWJ, flag, keycap, skin-tone, and variation-selector sequences)
/// and special characters or punctuation are rejected.
nonisolated enum LuggageNameValidator {

    /// Outcome produced by ``validate(_:)``.
    enum ValidationResult: Equatable, Sendable {
        /// The name is valid; associated value holds the trimmed, NFC-normalized name.
        case valid(String)
        /// The name is empty or contains only whitespace and newlines.
        case empty
        /// The name contains disallowed characters such as emojis or special symbols.
        case invalidCharacters
    }

    /// Validates a raw luggage name against the domain character rules.
    ///
    /// Leading and trailing whitespace and newlines are trimmed before inspecting characters.
    /// Canonical composition (NFC) is applied before checking Unicode scalars so decomposed
    /// accented letters (such as `e` + combining acute accent) are accepted while standalone
    /// combining marks and variation selectors are rejected.
    ///
    /// - Parameter rawName: The user-provided luggage name.
    /// - Returns: A ``ValidationResult`` indicating whether the name is valid, empty, or contains
    ///   disallowed characters.
    static func validate(_ rawName: String) -> ValidationResult {
        let trimmed = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return .empty
        }

        let normalized = trimmed.precomposedStringWithCanonicalMapping
        guard normalized.unicodeScalars.allSatisfy(isAllowedScalar) else {
            return .invalidCharacters
        }

        return .valid(normalized)
    }

    /// Checks whether a single Unicode scalar is allowed inside a luggage name.
    ///
    /// - Parameter scalar: A Unicode scalar from an NFC-normalized string.
    /// - Returns: `true` for ASCII spaces, ASCII digits (`0–9`), and non-emoji letters; otherwise `false`.
    private static func isAllowedScalar(_ scalar: Unicode.Scalar) -> Bool {
        if scalar == " " {
            return true
        }

        if scalar.value >= 0x30 && scalar.value <= 0x39 {
            return true
        }

        guard !scalar.properties.isEmoji, !scalar.properties.isEmojiPresentation else {
            return false
        }

        // Exclude ordinal indicator symbols (ª, º) that Unicode categorizes as otherLetter.
        if scalar.value == 0x00AA || scalar.value == 0x00BA {
            return false
        }

        switch scalar.properties.generalCategory {
        case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .otherLetter:
            return true
        default:
            return false
        }
    }
}
