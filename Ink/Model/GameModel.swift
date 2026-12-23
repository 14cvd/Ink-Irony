//
//  GameModel.swift
//  Ink
//
//  One word on screen: wraps InkEngine.GameEngine and adds the teacher's
//  reactions, haptics, sound and timing. No rules live here.
//

import Foundation
import Observation
import InkEngine

@MainActor
@Observable
final class GameModel {
    let request: PlayRequest
    let word: Word
    private(set) var engine: GameEngine
    private(set) var line: String
    private(set) var mood: TeacherMood = .calm
    /// Short message under the power-ups, e.g. "30 ink needed".
    private(set) var notice: String?
    /// Hit (true) or miss (false) per guess, for the spoiler-free Daily share.
    private(set) var pattern: [Bool] = []

    private let startedAt = Date()
    /// Time spent before the word was left and reopened.
    private let earlierSeconds: Int
    private(set) var seconds = 0
    private var moves: [Move] = []
    private unowned let app: AppState

    init(request: PlayRequest, word: Word, app: AppState) {
        self.request = request
        self.word = word
        self.app = app
        let open = app.openKey(for: request).flatMap { app.progress.openWords[$0] }
        let moves = open?.moves ?? []
        self.moves = moves
        earlierSeconds = open?.seconds ?? 0
        engine = GameEngine.resumed(
            word: word.text,
            lives: Self.lives(for: request.mode),
            ink: app.progress.ink,
            powerUpsAllowed: Self.powerUpsAllowed(for: request.mode),
            locale: request.language.locale,
            alphabet: request.language.alphabet,
            moves: moves
        )
        pattern = moves.compactMap { [word] move in
            guard case .guess(let letter) = move else { return nil }
            return Self.isHit(letter, in: word)
        }
        let isFinal: Bool = if case .semester(_, let w) = request.mode { SemesterPlan.isFinalExam(word: w) } else { false }
        line = moves.isEmpty ? app.teacherLine(isFinal ? .finalExamStart : .wordStart) : L10n.t("game.resumed")
        seconds = earlierSeconds
        // Saved before the first guess, so leaving at once does not swap the word either.
        save()
    }

    private static func isHit(_ letter: String, in word: Word) -> Bool {
        var probe = GameEngine(word: word.text, lives: 1, ink: 0, locale: word.language.locale, alphabet: word.language.alphabet)
        guard let first = letter.first, case .hit = probe.guess(first) else { return false }
        return true
    }

    static func lives(for mode: PlayMode) -> Int {
        switch mode {
        case .semester(let number, let word): SemesterPlan.lives(semester: number, word: word)
        case .free(let level, _): level.lives
        case .daily, .duel: 6
        }
    }

    static func powerUpsAllowed(for mode: PlayMode) -> Bool {
        switch mode {
        case .semester(_, let word): !SemesterPlan.isFinalExam(word: word)
        case .free: true
        case .daily, .duel: false
        }
    }

    // MARK: Derived

    var isOver: Bool { engine.status != .playing }
    var won: Bool { engine.status == .won }

    var doodleMood: DoodleMood {
        DoodleMood.forState(livesLeft: engine.livesLeft, lives: engine.lives, won: engine.status == .won, lost: engine.status == .lost)
    }

    func keyState(_ letter: Character) -> KeyState {
        if engine.hits.contains(letter) || engine.revealed.contains(letter) { return .hit }
        if engine.misses.contains(letter) || engine.erased.contains(letter) { return .miss }
        return isOver ? .locked : .idle
    }

    func canUse(_ powerUp: PowerUp) -> Bool {
        guard !isOver, engine.powerUpsAllowed, engine.ink >= powerUp.inkCost else { return false }
        switch powerUp {
        case .eraser: return !engine.misses.isEmpty
        case .reveal: return true
        case .hint: return !engine.isHintShown
        }
    }

    // MARK: Actions

    func tap(_ letter: Character) {
        notice = nil
        let outcome = engine.guess(letter)
        switch outcome {
        case .ignored:
            return
        case .hit:
            moves.append(Move(letter: letter))
            save()
            pattern.append(true)
            HapticService.shared.playPenStrike()
            AudioService.shared.play(.sfxCorrect)
            if engine.status == .won {
                finish()
            } else if engine.combo >= 3 {
                say(.combo, mood: .calm)
            } else {
                say(.correct, mood: .calm)
            }
        case .miss:
            moves.append(Move(letter: letter))
            save()
            pattern.append(false)
            HapticService.shared.playErrorPulse()
            AudioService.shared.play(.sfxWrong)
            if engine.status == .lost {
                finish()
            } else if engine.mistakes == 1 {
                say(.firstMistake, mood: .annoyed)
            } else if engine.livesLeft == 1 {
                say(.lowLives, mood: .annoyed)
            } else {
                say(.mistake, mood: .annoyed)
            }
        }
    }

    func use(_ powerUp: PowerUp) {
        do {
            try engine.use(powerUp)
            moves.append(Move(powerUp: powerUp))
            app.progress.ink = engine.ink
            save()
            notice = nil
            HapticService.shared.playPenStrike()
            AudioService.shared.play(.penScratch)
            if engine.status == .won {
                finish()
            } else {
                switch powerUp {
                case .eraser: say(.eraser, mood: .annoyed)
                case .reveal: say(.reveal, mood: .annoyed)
                case .hint: say(.hint, mood: .calm)
                }
            }
        } catch let error as GameEngine.PowerUpError {
            switch error {
            case .notEnoughInk(let needed, _): notice = L10n.t("power.needInk", needed)
            case .notAllowed: notice = L10n.t("power.notAllowed")
            default: break
            }
        } catch {}
    }

    /// Keeps the time spent when the player leaves mid-word. Moves and ink are saved as they happen.
    func leave() {
        save()
    }

    // MARK: Private

    private var elapsed: Int { earlierSeconds + Int(Date().timeIntervalSince(startedAt)) }

    /// Writes the word as it stands. A finished word is cleared by ResultRecorder, in the same
    /// write that grades it, so there is no moment to escape a loss.
    private func save() {
        guard let key = app.openKey(for: request), engine.status == .playing || app.progress.openWords[key] != nil else { return }
        guard !recorded else { return }
        app.progress.openWords[key] = OpenWord(
            text: word.text, category: word.category.rawValue, hint: word.hint, definition: word.definition,
            moves: moves, seconds: elapsed
        )
    }

    /// Set once the result is written, so a late `leave()` cannot reopen the word.
    private var recorded = false
    func markRecorded() { recorded = true }

    private func finish() {
        seconds = elapsed
        if engine.status == .won {
            HapticService.shared.playSuccessPulse()
            AudioService.shared.play(.checkmark)
            let trigger: TeacherTrigger = engine.mistakes == 0 ? .wonFlawless : (engine.livesLeft == 1 ? .wonNarrow : .won)
            say(trigger, mood: .pleased)
        } else {
            HapticService.shared.playErrorPulse()
            AudioService.shared.play(.pencilSnap)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { AudioService.shared.play(.paperTear) }
            say(.lost, mood: .annoyed)
        }
    }

    private func say(_ trigger: TeacherTrigger, mood: TeacherMood) {
        line = app.teacherLine(trigger, word: word.text)
        self.mood = mood
    }
}
