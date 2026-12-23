//
//  WordRepository.swift
//  Ink
//
//  Created by Cavid Abbasaliyev on 21.03.26.
//

import Foundation
import InkEngine

// MARK: - JSON Models (new flat format)

nonisolated public struct WordEntry: Decodable {
    public let word: String
    public let category: String
    public let hint: String
    public let definition: String
}

nonisolated public struct WordBank: Decodable {
    public let words: [WordEntry]
}

// MARK: - Word Repository
public actor WordRepository {
    public static let shared = WordRepository()
    
    private var bankCache: [String: [WordEntry]] = [:]
    private var difficultyCache: [String: [String: Double]] = [:]
    
    private init() {}
    
    /// Every entry for a language (cached after the first read).
    func allEntries(_ language: Language) -> [WordEntry] {
        loadEntries(for: language)
    }

    /// Word -> how hard it is within its language, 0 to 1.
    func difficulty(_ language: Language) -> [String: Double] {
        if let cached = difficultyCache[language.code] { return cached }
        let alphabet = Set(language.alphabet)
        let entries = allEntries(language)
        let spelled = entries.map { Self.onKeyboard($0.word, alphabet: alphabet) }
        let model = WordDifficulty(words: spelled)
        let levels = Dictionary(zip(entries.map(\.word), spelled.map(model.percentile)), uniquingKeysWith: { first, _ in first })
        difficultyCache[language.code] = levels
        return levels
    }

    /// Á is guessed with the A key in Spanish, so it counts as an A.
    private static func onKeyboard(_ word: String, alphabet: Set<Character>) -> String {
        String(word.map { char in
            alphabet.contains(char) ? char : String(char).folding(options: .diacriticInsensitive, locale: nil).first ?? char
        })
    }

    // MARK: - Private Helpers
    
    private func loadEntries(for language: Language) -> [WordEntry] {
        let key = language.rawValue.lowercased()
        if let cached = bankCache[key] { return cached }
        
        guard let url = Bundle.main.url(forResource: "words_\(key)", withExtension: "json") else {
            print("Warning: words_\(key).json not found. Using emergency fallback.")
            return emergencyFallback()
        }
        
        do {
            let data = try Data(contentsOf: url)
            let bank = try JSONDecoder().decode(WordBank.self, from: data)
            bankCache[key] = bank.words
            return bank.words
        } catch {
            print("Failed to decode words_\(key).json: \(error.localizedDescription)")
            return emergencyFallback()
        }
    }
    
    private func emergencyFallback() -> [WordEntry] {
        return [
            WordEntry(word: "HANGMAN", category: "random", hint: "It's a classic word guessing game.", definition: "A word game where players guess letters to reveal a hidden word."),
            WordEntry(word: "SKETCHBOOK", category: "random", hint: "Artists use this to draw.", definition: "A book of blank paper for sketching or drawing."),
            WordEntry(word: "TEACHER", category: "random", hint: "Someone who educates students.", definition: "A professional who instructs students in an educational setting."),
            WordEntry(word: "PENCIL", category: "random", hint: "You write with this.", definition: "A writing instrument made of graphite enclosed in wood."),
            WordEntry(word: "LIBRARY", category: "literature", hint: "A place full of books.", definition: "A building or room containing collections of books for reading or borrowing.")
        ]
    }
}
