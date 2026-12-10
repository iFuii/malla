//
//  LuggageNameValidatorTests.swift
//  MallaTests
//

import Foundation
import Testing
@testable import Malla

/// Unit tests for ``LuggageNameValidator`` and ``LuggageError/invalidCharacters``.
@Suite("LuggageNameValidator")
struct LuggageNameValidatorTests {

    @Test(
        "It should accept letters, Portuguese accents, cedilla, numbers, and spaces",
        arguments: [
            ("Mala de Viagem 1", "Mala de Viagem 1"),
            ("Mochila Média", "Mochila Média"),
            ("Mala de Mão 2026", "Mala de Mão 2026"),
            ("Ação Coração Çedilha", "Ação Coração Çedilha"),
            ("São Paulo 3", "São Paulo 3"),
            ("ÁÀÂÃÉÈÊÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ áàâãéèêíìîïóòôõöúùûüçñ", "ÁÀÂÃÉÈÊÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ áàâãéèêíìîïóòôõöúùûüçñ"),
            ("  Mala Grande 1  ", "Mala Grande 1"),
            ("12345", "12345"),
            // Decomposed NFD accents should normalize to NFC and succeed.
            ("Mochila Me\u{0301}dia", "Mochila Média"),
            ("Ac\u{0327}a\u{0303}o 2", "Ação 2")
        ]
    )
    func acceptsValidNames(_ testCase: (input: String, expected: String)) {
        #expect(LuggageNameValidator.validate(testCase.input) == .valid(testCase.expected))
    }

    @Test(
        "It should report empty for blank or whitespace-only names",
        arguments: ["", " ", "   ", "\n\t  "]
    )
    func reportsEmptyNames(input: String) {
        #expect(LuggageNameValidator.validate(input) == .empty)
    }

    @Test(
        "It should reject single, composite, ZWJ, flag, keycap, and variation-selector emojis",
        arguments: [
            "🧳",
            "✈️",
            "Mala 🧳",
            "✈️ Viagem",
            "Mochila 😀 1",
            "Mala 👨‍👩‍👧‍👦",
            "Mala 🇧🇷",
            "Mala 👋🏽",
            "Mala 1️⃣",
            "Mala #️⃣",
            "Mala ❤️",
            "Mala ℹ️",
            "Mala ℹ"
        ]
    )
    func rejectsEmojis(input: String) {
        #expect(LuggageNameValidator.validate(input) == .invalidCharacters)
    }

    @Test(
        "It should reject special characters, punctuation, symbols, and embedded line breaks",
        arguments: [
            "Mala@1",
            "Mala#1",
            "Mala$1",
            "Mala%1",
            "Mala!",
            "Mala?",
            "Mala*",
            "Mala/1",
            "Mala_1",
            "Mala-1",
            "Mala.1",
            "Mala,1",
            "Mala(1)",
            "Mala+1",
            "Mala=1",
            "Mala&1",
            "Mala's",
            "Mala\"1",
            "Mala ²",
            "1ª Mala",
            "2º Mala",
            "Mala\n1",
            "Mala\t1"
        ]
    )
    func rejectsSpecialCharacters(input: String) {
        #expect(LuggageNameValidator.validate(input) == .invalidCharacters)
    }

    @Test("LuggageError.invalidCharacters should expose the localized Portuguese description")
    func invalidCharactersErrorDescription() {
        #expect(
            LuggageError.invalidCharacters.errorDescription
                == "O nome da mala não pode conter emojis ou caracteres especiais."
        )
    }
}
