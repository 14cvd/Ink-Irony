//
//  PlayFlowView.swift
//  Ink
//
//  Full-screen flow for one word: pick the word, play it, record it the moment
//  it ends, show the graded exam, then the next word or back to the desk.
//

import SwiftUI
import SwiftData
import InkEngine

struct PlayFlowView: View {
    @Environment(AppState.self) private var app
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var request: PlayRequest
    @State private var model: GameModel?
    @State private var summary: ResultSummary?
    @State private var showingResult = false

    init(request: PlayRequest) {
        _request = State(initialValue: request)
    }

    var body: some View {
        ZStack {
            NotebookPaper()
            if let model {
                if showingResult, let summary {
                    ResultView(summary: summary, next: nextAction, close: close)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                } else {
                    GameScreen(model: model, close: close)
                        .overlay {
                            if model.isOver, let summary {
                                GameOverOverlay(model: model, summary: summary) {
                                    withAnimation(.easeInOut(duration: 0.35)) { showingResult = true }
                                } close: {
                                    close()
                                }
                            }
                        }
                        .onChange(of: model.isOver) { _, over in
                            if over { summary = ResultRecorder.record(model, app: app, context: context) }
                        }
                }
            } else {
                ProgressView().tint(InkColor.ink)
            }
        }
        .task(id: request.id) { await load() }
    }

    // MARK: Flow

    private func load() async {
        let word = await pickWord(for: request)
        summary = nil
        showingResult = false
        let model = GameModel(request: request, word: word, app: app)
        self.model = model
        // The app was closed between the last guess and the grade: grade it now.
        if model.isOver { summary = ResultRecorder.record(model, app: app, context: context) }
    }

    private func pickWord(for request: PlayRequest) async -> Word {
        #if DEBUG
        if StoreDemo.isOn { return StoreDemo.word(for: request.language) }
        #endif
        let repo = WordRepository.shared
        if let key = app.openKey(for: request), let open = app.progress.openWords[key] {
            return Word(open, language: request.language)
        }
        // Words already played wait until the rest are used, and the next two weeks of Dailies stay a surprise.
        let played = app.progress.seen[request.language.code] ?? []
        let count = await repo.dailyListCount(language: request.language)
        let upcoming = await repo.dailyWords(language: request.language, indexes: (0..<14).map { app.schedule.wordIndex(forNumber: app.todayNumber + $0, count: count) })
        switch request.mode {
        case .semester(let number, _):
            return await repo.semesterWord(language: request.language, semester: number, played: played, reserved: upcoming)
        case .free(let level, let category):
            return await repo.freeWord(language: request.language, level: level, category: category, played: played, reserved: upcoming)
        case .daily(let number):
            return await repo.dailyWord(language: request.language, index: app.schedule.wordIndex(forNumber: number, count: count))
        case .duel:
            preconditionFailure("DuelView brings its own word")
        }
    }

    /// What "Next word" does on the result screen, or nil when there is no next word here.
    private var nextAction: (() -> Void)? {
        switch request.mode {
        case .semester:
            guard let next = app.nextSemesterWord else { return nil }
            let mode = PlayMode.semester(number: next.semester, word: next.word)
            guard !mode.needsFullNotebook || app.store.access.isFull else {
                return {
                    app.offerAfterPlay = true
                    close()
                }
            }
            return { advance(to: mode) }
        case .free(let level, let category):
            return { advance(to: .free(level: level, category: category)) }
        case .daily, .duel:
            return nil
        }
    }

    private func advance(to mode: PlayMode) {
        model = nil
        request = PlayRequest(language: request.language, mode: mode)
    }

    private func close() {
        model?.leave()
        dismiss()
    }
}

/// Bottom card the moment the word ends: the stamp, one line, two ways out.
private struct GameOverOverlay: View {
    let model: GameModel
    let summary: ResultSummary
    let showResult: () -> Void
    let close: () -> Void
    @State private var visible = false

    var body: some View {
        ZStack(alignment: .bottom) {
            InkColor.scrim.ignoresSafeArea()
                .opacity(visible ? 1 : 0)
            VStack(spacing: 12) {
                RubberStamp(
                    text: L10n.t(model.won ? "over.escaped" : "over.detention"),
                    color: model.won ? InkColor.correct : InkColor.teacher
                )
                Text(model.won
                     ? L10n.t("over.wonNote", summary.result.score, summary.result.mistakes)
                     : L10n.t("over.lostNote", model.word.text))
                    .font(.inkVoice(15))
                    .foregroundStyle(InkColor.secondary)
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("over.note")
                Button(handwritten: L10n.t("over.seeExam"), action: showResult)
                    .buttonStyle(.inkPrimary)
                    .accessibilityIdentifier("over.seeExam")
                Button(handwritten: L10n.t("result.backToDesk"), action: close)
                    .buttonStyle(.inkSecondary)
                    .accessibilityIdentifier("over.close")
            }
            .padding(22)
            .inkCard(raised: true, tilt: -1.2)
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
            .offset(y: visible ? 0 : 400)
        }
        .onAppear {
            // Let the last stroke and the Doodle's reaction play first.
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.9)) { visible = true }
        }
    }
}
