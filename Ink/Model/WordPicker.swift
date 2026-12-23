//
//  WordPicker.swift
//  Ink
//
//  Which word comes next. The Daily walks one fixed order, the same on every
//  device; semesters and free play take a word of the right difficulty that
//  the player has not had yet. A started word is saved at once (OpenWord), so
//  a random pick cannot be rerolled by leaving.
//

import Foundation
import InkEngine

/// Stable across launches and devices (unlike String.hashValue, see B-04).
nonisolated struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: String) {
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in seed.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x100000001b3
        }
        state = hash
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

nonisolated struct SemesterTheme {
    /// Slice of the word list by WordDifficulty percentile.
    let difficulty: ClosedRange<Double>
    let maxLetters: Int
    let categories: [GameCategory]

    static func forSemester(_ semester: Int) -> SemesterTheme {
        switch semester {
        case 1: SemesterTheme(difficulty: 0...0.25, maxLetters: 9, categories: [.food, .sports, .music])
        case 2: SemesterTheme(difficulty: 0.1...0.4, maxLetters: 10, categories: [.food, .sports, .music, .geography])
        case 3: SemesterTheme(difficulty: 0.25...0.6, maxLetters: 15, categories: [.science, .geography])
        case 4: SemesterTheme(difficulty: 0.4...0.75, maxLetters: 15, categories: [.literature, .movies])
        case 5: SemesterTheme(difficulty: 0.55...0.9, maxLetters: 15, categories: [])
        default: SemesterTheme(difficulty: 0.7...1, maxLetters: 15, categories: [])
        }
    }
}

nonisolated extension Difficulty {
    /// Slice of the word list by WordDifficulty percentile.
    var percentiles: ClosedRange<Double> {
        switch self {
        case .easy: 0...0.25
        case .medium: 0.25...0.5
        case .hard: 0.5...0.75
        case .nightmare: 0.75...1
        }
    }
}

nonisolated extension Word {
    init(_ entry: WordEntry, language: Language) {
        self.init(
            text: entry.word,
            language: language,
            category: GameCategory(rawValue: entry.category.lowercased()) ?? .random,
            hint: entry.hint,
            definition: entry.definition
        )
    }

    init(_ open: OpenWord, language: Language) {
        self.init(text: open.text, language: language, category: GameCategory(rawValue: open.category) ?? .random, hint: open.hint, definition: open.definition)
    }
}

extension WordRepository {

    func semesterWord(language: Language, semester: Int, played: Set<String>, reserved: Set<String>) -> Word {
        let theme = SemesterTheme.forSemester(semester)
        let topics = Set(theme.categories.map(\.rawValue))
        return pick(language: language, difficulty: theme.difficulty, played: played, reserved: reserved) {
            $0.word.filter(\.isLetter).count <= theme.maxLetters && (topics.isEmpty || topics.contains($0.category.lowercased()))
        }
    }

    func freeWord(language: Language, level: Difficulty, category: GameCategory, played: Set<String>, reserved: Set<String>) -> Word {
        pick(language: language, difficulty: level.percentiles, played: played, reserved: reserved) {
            category == .random || $0.category.lowercased() == category.rawValue
        }
    }

    /// Short clues and no monsters: the clock is the difficulty.
    func blitzWord(language: Language, played: Set<String>, reserved: Set<String>) -> Word {
        pick(language: language, difficulty: 0...0.6, played: played, reserved: reserved) { $0.word.filter(\.isLetter).count <= 9 }
    }

    /// The Daily Exam word for an index from DailySchedule.wordIndex.
    func dailyWord(language: Language, index: Int) -> Word {
        let order = dailyOrder(language)
        return Word(order[index % order.count], language: language)
    }

    /// Dailies that must not be met early in another mode.
    func dailyWords(language: Language, indexes: [Int]) -> Set<String> {
        let order = dailyOrder(language)
        return Set(indexes.map { order[$0 % order.count].word })
    }

    func dailyListCount(language: Language) -> Int { allEntries(language).count }

    private func dailyOrder(_ language: Language) -> [WordEntry] {
        var generator = SeededGenerator(seed: "daily-\(language.code)")
        return allEntries(language).shuffled(using: &generator)
    }

    /// A random entry that fits. When everything that fits was played, a played one comes back
    /// before the difficulty or the topic is bent.
    private func pick(language: Language, difficulty: ClosedRange<Double>, played: Set<String>, reserved: Set<String>, where fits: (WordEntry) -> Bool) -> Word {
        let entries = allEntries(language).filter { !reserved.contains($0.word) }
        let levels = self.difficulty(language)
        let level = { (entry: WordEntry) in difficulty.contains(levels[entry.word] ?? 0) }
        let fitting = entries.filter { fits($0) && level($0) }
        let entry = fitting.filter { !played.contains($0.word) }.randomElement()
            ?? fitting.randomElement()
            ?? entries.filter(level).randomElement()
            ?? allEntries(language)[0]
        return Word(entry, language: language)
    }
}
