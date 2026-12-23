//
//  BlitzView.swift
//  Ink
//
//  Ninety seconds, as many words as fit. The clue is free, a solved word adds
//  time, a lost one only costs the time it took. The clock stops while a
//  finished word is shown and while the app is in the background.
//

import SwiftUI
import SwiftData
import InkData
import InkEngine

@MainActor
@Observable
final class BlitzModel {
    private(set) var word: Word?
    private(set) var engine: GameEngine?
    /// Whole seconds, as shown. The exact time is not observed, so the screen redraws once a second.
    private(set) var secondsLeft = Int(Rules.blitzSeconds)
    @ObservationIgnored private var remaining = Rules.blitzSeconds {
        didSet {
            let shown = Int(remaining.rounded(.up))
            if shown != secondsLeft { secondsLeft = shown }
        }
    }
    private(set) var solved: [Word] = []
    private(set) var isFinished = false
    private(set) var isNewBest = false
    private(set) var line = ""
    /// True while the clock runs.
    var isRunning: Bool { engine?.status == .playing && !isFinished }

    private var used: Set<String> = []
    private var reserved: Set<String> = []
    private unowned let app: AppState
    private let context: ModelContext
    private let language: Language

    init(app: AppState, context: ModelContext) {
        self.app = app
        self.context = context
        language = app.language
        line = L10n.t("blitz.start")
        #if DEBUG
        // `-blitzSeconds 15` keeps UI tests short.
        let short = UserDefaults.standard.double(forKey: "blitzSeconds")
        if short > 0 { remaining = short }
        #endif
    }

    func start() async {
        guard word == nil else { return }
        let count = await WordRepository.shared.dailyListCount(language: language)
        reserved = await WordRepository.shared.dailyWords(language: language, indexes: (0..<14).map { app.schedule.wordIndex(forNumber: app.todayNumber + $0, count: count) })
        await nextWord()
    }

    func tick(_ seconds: Double) {
        guard isRunning else { return }
        remaining = max(0, remaining - seconds)
        if remaining == 0 { finish() }
    }

    func tap(_ letter: Character) {
        guard isRunning, var engine else { return }
        let outcome = engine.guess(letter)
        self.engine = engine
        switch outcome {
        case .ignored: return
        case .hit:
            HapticService.shared.playPenStrike()
            AudioService.shared.play(.sfxCorrect)
        case .miss:
            HapticService.shared.playErrorPulse()
            AudioService.shared.play(.sfxWrong)
        }
        guard engine.status != .playing, let word else { return }
        used.insert(word.text)
        let won = engine.status == .won
        if won {
            solved.append(word)
            remaining += Rules.blitzBonus
            line = app.teacherLine(.correct)
            save(word, engine: engine)
        } else {
            line = app.teacherLine(.mistake)
        }
        Task {
            // Long enough to read a word that was missed.
            try? await Task.sleep(for: .seconds(won ? 0.6 : 1.4))
            await nextWord()
        }
    }

    func keyState(_ letter: Character) -> KeyState {
        guard let engine else { return .locked }
        if engine.hits.contains(letter) { return .hit }
        if engine.misses.contains(letter) { return .miss }
        return engine.status == .playing ? .idle : .locked
    }

    private func nextWord() async {
        guard !isFinished else { return }
        let played = (app.progress.seen[language.code] ?? []).union(used)
        let next = await WordRepository.shared.blitzWord(language: language, played: played, reserved: reserved.union(used))
        word = next
        engine = GameEngine(word: next.text, lives: Rules.blitzLives, ink: 0, powerUpsAllowed: false, locale: language.locale, alphabet: language.alphabet)
    }

    /// Solved words go to the notebook at once, so nothing is lost if the player leaves early.
    private func save(_ word: Word, engine: GameEngine) {
        context.insert(GameSession(
            word: word.text, language: language.rawValue, difficulty: "Blitz", category: word.category.rawValue,
            score: engine.result?.score ?? 0, isWin: true, wrongGuesses: engine.mistakes
        ))
        try? context.save()
        ScoreManager.shared.recalculateStats()
        app.progress.wordsSolved += 1
        app.progress.ink += Rules.inkPerBlitzWord
        app.progress.seen[language.code, default: []].insert(word.text)
        if solved.count > app.progress.blitzBest[language.code] ?? 0 {
            app.progress.blitzBest[language.code] = solved.count
            isNewBest = true
        }
    }

    private func finish() {
        isFinished = true
        HapticService.shared.playSuccessPulse()
        AudioService.shared.play(.stamp)
        line = app.teacherLine(solved.count >= 5 ? .gradeA : (solved.isEmpty ? .gradeF : .gradeC))
        if isNewBest && solved.count >= 5 { app.ratingMoment = true }
    }
}

struct BlitzView: View {
    @Environment(AppState.self) private var app
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var model: BlitzModel?

    var body: some View {
        ZStack {
            NotebookPaper()
            if let model {
                if model.isFinished {
                    BlitzResult(model: model, again: restart, close: { dismiss() })
                        .transition(.opacity)
                } else {
                    BlitzBoard(model: model, close: { dismiss() })
                }
            }
        }
        .animation(.easeOut(duration: 0.2), value: model?.isFinished)
        .task {
            restart()
        }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            let clock = ContinuousClock()
            var last = clock.now
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(100))
                let now = clock.now
                model?.tick((now - last) / .seconds(1))
                last = now
            }
        }
    }

    private func restart() {
        let fresh = BlitzModel(app: app, context: context)
        model = fresh
        Task { await fresh.start() }
    }
}

/// Its own view, so that a tick redraws the clock and not the keyboard.
private struct BlitzClock: View {
    let model: BlitzModel

    var body: some View {
        let seconds = model.secondsLeft
        Text(String(format: "%d:%02d", seconds / 60, seconds % 60))
            .font(.inkVoice(34, relativeTo: .largeTitle))
            .monospacedDigit()
            .foregroundStyle(seconds <= 10 ? InkColor.teacher : InkColor.ink)
            .accessibilityLabel(L10n.t("blitz.time", seconds))
            .accessibilityIdentifier("blitz.clock")
    }
}

private struct BlitzBoard: View {
    let model: BlitzModel
    let close: () -> Void

    var body: some View {
        GeometryReader { proxy in
            let compact = proxy.size.height < 640
            VStack(spacing: compact ? 8 : 14) {
                HStack {
                    InkIconButton(systemName: "xmark", label: L10n.t("game.leave"), identifier: "blitz.close", action: close)
                    Spacer()
                    BlitzClock(model: model)
                    Spacer()
                    InkChip(systemName: "checkmark", symbolColor: InkColor.correct, text: "\(model.solved.count)")
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(L10n.t("blitz.solved", model.solved.count))
                        .accessibilityIdentifier("blitz.solved")
                }
                // Room for two lines, so a longer remark does not push the clue.
                TeacherRow(text: model.line, avatarSize: compact ? 40 : 48)
                    .frame(minHeight: compact ? 58 : 64)
                if let word = model.word, let engine = model.engine {
                    clue(word, engine: engine)
                    Spacer(minLength: 0)
                    WordSlots(slots: engine.slots, answer: engine.status == .lost ? Array(word.text) : nil)
                        .frame(height: word.text.count > 12 && word.text.contains(" ") ? 96 : 58)
                        .padding(.horizontal, 4)
                }
                Spacer(minLength: 0)
                LetterKeyboard(alphabet: L10n.language.alphabet, state: model.keyState, keyHeight: compact ? 40 : 50, onTap: model.tap)
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, compact ? 4 : 8)
        }
    }

    private func clue(_ word: Word, engine: GameEngine) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Overline(text: word.category.displayName(for: L10n.language), color: InkColor.teacher)
                Spacer()
                HStack(spacing: 5) {
                    ForEach(0..<engine.lives, id: \.self) { index in
                        Image(systemName: index < engine.livesLeft ? "pencil" : "xmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(index < engine.livesLeft ? InkColor.ink : InkColor.teacher)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(L10n.livesLeft(engine.livesLeft, of: engine.lives))
                .accessibilityIdentifier("blitz.lives")
            }
            Text(word.hint)
                .font(.inkUI(16, relativeTo: .body))
                .foregroundStyle(InkColor.ink)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("blitz.clue")
        }
        .padding(14)
        .inkCard(raised: true)
    }
}

private struct BlitzResult: View {
    @Environment(AppState.self) private var app
    let model: BlitzModel
    let again: () -> Void
    let close: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Overline(text: L10n.t("mode.blitz"))
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(handwritten: "\(model.solved.count)")
                            .font(.inkDisplay(72, relativeTo: .largeTitle))
                            .foregroundStyle(InkColor.teacher)
                        Text(L10n.t("blitz.resultLabel"))
                            .font(.inkUI(16, relativeTo: .body))
                            .foregroundStyle(InkColor.ink)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("blitz.result")
                    if let best = app.progress.blitzBest[L10n.language.code] {
                        Text(L10n.t(model.isNewBest ? "blitz.newBest" : "blitz.best", best))
                            .font(.inkUI(14, weight: .bold, relativeTo: .callout))
                            .foregroundStyle(model.isNewBest ? InkColor.correct : InkColor.secondary)
                    }
                    TeacherRow(text: model.line, mood: model.isNewBest ? .pleased : .calm)
                    if !model.solved.isEmpty {
                        FlowRow {
                            ForEach(model.solved) { InkChip(text: $0.text, fill: InkColor.paper) }
                        }
                        InkChip(systemName: "drop.fill", text: "+\(model.solved.count * Rules.inkPerBlitzWord)")
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .inkCard(raised: true)
                .padding(.horizontal, 18)
                .padding(.top, 24)
                .padding(.bottom, 8)
            }
            VStack(spacing: 6) {
                HStack(spacing: 10) {
                    Button(handwritten: L10n.t("blitz.again"), action: again)
                        .buttonStyle(.inkPrimary)
                        .accessibilityIdentifier("blitz.again")
                    if !model.solved.isEmpty {
                        ShareLink(item: L10n.t("blitz.share", model.solved.count) + "\n" + L10n.storeLink) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(InkColor.ink)
                                .frame(width: 56, height: 56)
                                .inkCard(radius: InkRadius.button)
                        }
                        .accessibilityLabel(L10n.t("result.share"))
                    }
                }
                Button(L10n.t("result.backToDesk"), action: close)
                    .font(.inkUI(14, relativeTo: .callout))
                    .underline()
                    .foregroundStyle(InkColor.ink)
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("blitz.done")
            }
            .padding(.horizontal, 18)
        }
        .padding(.bottom, 8)
    }
}
