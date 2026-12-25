//
//  PlayerProgress.swift
//  Ink
//
//  v2 progress that is not a played session: ink drops, semesters per
//  language, Daily Exam results. Saved as one JSON file next to the
//  SwiftData store; sessions stay in SwiftData (SchemaV1, unchanged).
//

import Foundation
import InkEngine

struct LanguageProgress: Codable, Equatable {
    var current = SemesterProgress(semester: 1)
    /// How many times the current semester was retaken; changes its word picks.
    var attempt = 0
    /// Grades of passed semesters, keyed by semester number.
    var passed: [Int: [Grade]] = [:]

    var allGrades: [Grade] {
        passed.keys.sorted().flatMap { passed[$0] ?? [] } + current.grades
    }

    var gpa: Double? { Grade.gpa(of: allGrades) }

    /// Every semester up to and including the current one is open.
    var highestOpen: Int { current.semester }
    var isFinishedPhD: Bool { current.semester == SemesterPlan.count && current.passed }
}

struct DailyRecord: Codable, Equatable {
    let won: Bool
    let mistakes: Int
    let seconds: Int
    /// One entry per guess, true for a hit. Shared without the word.
    let pattern: [Bool]
}

/// A word left before its end, so it goes on where it stopped.
nonisolated struct OpenWord: Codable, Equatable {
    let text: String
    let category: String
    let hint: String
    let definition: String
    var moves: [Move] = []
    var seconds = 0
}

struct PlayerProgress: Codable, Equatable {
    var ink = Rules.startingInk
    var languages: [String: LanguageProgress] = [:]
    /// language code -> Daily Exam number -> result
    var daily: [String: [Int: DailyRecord]] = [:]
    var wordsSolved = 0
    var lastSeen: Date?
    /// Semester and Daily words in progress, keyed by `PlayMode.openKey`.
    var openWords: [String: OpenWord] = [:]
    /// language code -> words already played, so they come back only when the list runs out.
    var seen: [String: Set<String>] = [:]
    /// language code -> most words solved in one Blitz
    var blitzBest: [String: Int] = [:]

    func language(_ language: Language) -> LanguageProgress {
        languages[language.code] ?? LanguageProgress()
    }

    mutating func update(_ language: Language, _ change: (inout LanguageProgress) -> Void) {
        var value = self.language(language)
        change(&value)
        languages[language.code] = value
    }

    func dailyRecord(_ language: Language, number: Int) -> DailyRecord? {
        daily[language.code]?[number]
    }

    func dailyNumbersPlayed(_ language: Language) -> Set<Int> {
        Set(daily[language.code]?.keys.map { $0 } ?? [])
    }
}

extension PlayerProgress {
    /// Every field may be missing: a file written by an older version must load, not be set aside.
    init(from decoder: any Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        self.init()
        ink = try box.decodeIfPresent(Int.self, forKey: .ink) ?? ink
        languages = try box.decodeIfPresent([String: LanguageProgress].self, forKey: .languages) ?? [:]
        daily = try box.decodeIfPresent([String: [Int: DailyRecord]].self, forKey: .daily) ?? [:]
        wordsSolved = try box.decodeIfPresent(Int.self, forKey: .wordsSolved) ?? 0
        lastSeen = try box.decodeIfPresent(Date.self, forKey: .lastSeen)
        openWords = try box.decodeIfPresent([String: OpenWord].self, forKey: .openWords) ?? [:]
        seen = try box.decodeIfPresent([String: Set<String>].self, forKey: .seen) ?? [:]
        blitzBest = try box.decodeIfPresent([String: Int].self, forKey: .blitzBest) ?? [:]
    }
}

/// Reads and writes `progress.json`. A damaged file is kept aside, never deleted.
enum ProgressStore {
    static var url: URL {
        URL.applicationSupportDirectory.appending(path: "progress.json")
    }

    static func load(from url: URL = url) -> PlayerProgress {
        guard let data = try? Data(contentsOf: url) else { return PlayerProgress() }
        do {
            return try JSONDecoder().decode(PlayerProgress.self, from: data)
        } catch {
            let aside = url.deletingLastPathComponent().appending(path: "progress.unreadable-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: url, to: aside)
            return PlayerProgress()
        }
    }

    static func save(_ progress: PlayerProgress, to url: URL = url) {
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        guard let data = try? JSONEncoder().encode(progress) else { return }
        try? data.write(to: url, options: .atomic)
    }
}
