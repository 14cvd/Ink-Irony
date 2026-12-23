//
//  AppState.swift
//  Ink
//
//  One observable object for the whole app: settings, progress, the teacher
//  and the word being played. Views read it from the environment.
//

import Foundation
import Observation
import SwiftUI
import InkEngine

enum PlayMode: Equatable {
    case semester(number: Int, word: Int)
    case free(level: Difficulty, category: GameCategory)
    case daily(number: Int)
    /// A word written by the other player. Never recorded.
    case duel

    /// Where a word left halfway is kept, or nil for modes that can be left freely.
    func openKey(language: Language, attempt: Int) -> String? {
        switch self {
        case .semester(let number, let word): "\(language.code).semester.\(number).\(word).\(attempt)"
        case .daily(let number): "\(language.code).daily.\(number)"
        case .free, .duel: nil
        }
    }

    /// Part of the full notebook (see AccessRule).
    var needsFullNotebook: Bool {
        switch self {
        case .semester(let number, _): number > AccessRule.freeSemesters
        case .free(let level, _): level == .hard || level == .nightmare
        case .daily: false
        case .duel: true
        }
    }
}

struct PlayRequest: Identifiable, Equatable {
    let id = UUID()
    let language: Language
    let mode: PlayMode
}

@MainActor
@Observable
final class AppState {
    var progress: PlayerProgress {
        didSet { ProgressStore.save(progress) }
    }

    var language: Language {
        didSet {
            ScoreManager.shared.uiLanguage = language
            L10n.language = language
        }
    }

    var tone: TeacherTone {
        didSet { UserDefaults.standard.set(tone.rawValue, forKey: Keys.tone) }
    }

    var theme: InkThemeChoice {
        didSet { UserDefaults.standard.set(theme.rawValue, forKey: Keys.theme) }
    }

    var hasOnboarded: Bool {
        didSet { UserDefaults.standard.set(hasOnboarded, forKey: Keys.onboarded) }
    }

    var playRequest: PlayRequest?
    var selectedTab: MainTab = .desk
    var showSettings = false
    var showNotebookOffer = false
    /// The next semester is in the full notebook: show the offer once the exam is put away.
    var offerAfterPlay = false
    /// A good result was just graded. Turned into `askForRating` back on the Desk.
    var ratingMoment = false
    var askForRating = false

    let store = PurchaseStore()
    let teacher = TeacherVoice()
    let schedule = DailySchedule()

    /// Days since the player last opened the app, measured at launch.
    let daysAway: Int

    enum Keys {
        static let tone = "teacherTone"
        static let theme = "appTheme"
        static let ratedVersion = "ratingAskedVersion"
        /// v2 key: v1 players ("hasSeenOnboarding") also see the intro and the form once.
        static let onboarded = "onboardedV2"
    }

    init() {
        let defaults = UserDefaults.standard
        var loaded = ProgressStore.load()
        let now = Date()
        daysAway = loaded.lastSeen.map { Calendar.current.dateComponents([.day], from: $0, to: now).day ?? 0 } ?? 0
        loaded.lastSeen = now
        progress = loaded
        language = ScoreManager.shared.uiLanguage
        tone = TeacherTone(rawValue: defaults.string(forKey: Keys.tone) ?? "") ?? .strict
        theme = InkThemeChoice(rawValue: defaults.string(forKey: Keys.theme) ?? "") ?? .system
        hasOnboarded = defaults.bool(forKey: Keys.onboarded)
        L10n.language = language
        #if DEBUG
        // UI tests that need a new player: `-freshProgress YES`.
        if defaults.bool(forKey: "freshProgress") { progress = PlayerProgress(lastSeen: now) }
        if StoreDemo.isOn {
            StoreDemo.seed(&progress, language: language, today: schedule.number(for: now))
        }
        #endif
        // A Daily that was never finished is over once its day is.
        let today = schedule.number(for: now)
        progress.openWords = progress.openWords.filter { key, _ in
            let parts = key.split(separator: ".")
            return !(parts.count == 3 && parts[1] == "daily" && Int(parts[2]) != today)
        }
        ProgressStore.save(progress)
    }

    // MARK: Derived

    var languageProgress: LanguageProgress { progress.language(language) }

    var gpaText: String {
        languageProgress.gpa.map { String(format: "%.1f", $0) } ?? "—"
    }

    var todayNumber: Int { schedule.number(for: Date()) }

    var todaysDaily: DailyRecord? { progress.dailyRecord(language, number: todayNumber) }

    var dailyStreak: Int {
        DailyStreak.current(played: progress.dailyNumbersPlayed(language), today: todayNumber, schedule: schedule)
    }

    /// The next semester word, or nil when every semester is passed.
    var nextSemesterWord: (semester: Int, word: Int)? {
        let current = languageProgress.current
        guard let word = current.nextWord else { return nil }
        return (current.semester, word)
    }

    func teacherLine(_ trigger: TeacherTrigger, word: String? = nil) -> String {
        teacher.line(trigger, tone: tone, language: language, word: word)
    }

    // MARK: Actions

    /// Opens the word, or the offer when the mode is outside the free part.
    func play(_ mode: PlayMode) {
        guard !mode.needsFullNotebook || store.access.isFull else {
            showNotebookOffer = true
            return
        }
        playRequest = PlayRequest(language: language, mode: mode)
    }

    func playNextSemesterWord() {
        guard let next = nextSemesterWord else { return }
        play(.semester(number: next.semester, word: next.word))
    }

    /// A game screen has closed. At most one thing follows it: the offer, or the rating question
    /// (once per version, and Apple shows it three times a year at most).
    func playEnded() {
        ReminderService.plan(app: self)
        defer { ratingMoment = false; offerAfterPlay = false }
        if offerAfterPlay {
            showNotebookOffer = true
            return
        }
        let defaults = UserDefaults.standard
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        guard ratingMoment, defaults.string(forKey: Keys.ratedVersion) != version, !defaults.bool(forKey: "skipSplash") else { return }
        defaults.set(version, forKey: Keys.ratedVersion)
        askForRating = true
    }

    func openKey(for request: PlayRequest) -> String? {
        request.mode.openKey(language: request.language, attempt: progress.language(request.language).attempt)
    }

    func resetProgress() {
        progress = PlayerProgress(lastSeen: Date())
        StatsManager.resetAll()
        hasOnboarded = true
    }
}
