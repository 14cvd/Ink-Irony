//
//  DuelView.swift
//  Ink
//
//  Two players, one phone. Each writes a word for the other; solving beats not
//  solving, then fewer mistakes win. Nothing here is recorded or graded.
//

import SwiftUI
import InkEngine

struct DuelView: View {
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss

    private enum Step {
        case write, pass, play(GameModel), verdict
    }

    private struct Turn { let solved: Bool; let mistakes: Int }

    @State private var step = Step.write
    @State private var draft = ""
    @State private var word: Word?
    /// Results of the guessers: player 2 guesses first, then player 1.
    @State private var turns: [Turn] = []
    @FocusState private var writing: Bool

    private var writer: Int { turns.count % 2 == 0 ? 1 : 2 }
    private var guesser: Int { 3 - writer }

    var body: some View {
        ZStack {
            NotebookPaper()
            switch step {
            case .write: write
            case .pass: pass
            case .play(let model): play(model)
            case .verdict: verdict
            }
        }
    }

    // MARK: Steps

    private var write: some View {
        page {
            Text(handwritten: L10n.t("duel.write", writer))
                .font(.inkDisplay(32, relativeTo: .largeTitle))
                .foregroundStyle(InkColor.ink)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
            TeacherRow(text: L10n.t("duel.teacher", guesser))
            VStack(alignment: .leading, spacing: 6) {
                TextField(L10n.t("duel.placeholder"), text: $draft)
                    .font(.inkDisplay(32, relativeTo: .title))
                    .foregroundStyle(InkColor.inkDrop)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .focused($writing)
                    .onSubmit(submit)
                    .accessibilityIdentifier("duel.word")
                Rectangle().fill(InkColor.ink).frame(height: 2)
                Text(L10n.t("duel.rule", Rules.duelLetters.lowerBound, Rules.duelLetters.upperBound))
                    .font(.inkUI(13, relativeTo: .footnote))
                    .foregroundStyle(InkColor.secondary)
            }
            .padding(18)
            .inkCard(raised: true)
        } footer: {
            Button(handwritten: L10n.t("duel.ready"), action: submit)
                .buttonStyle(.inkPrimary)
                .disabled(draftWord == nil)
                .compositingGroup()
                .opacity(draftWord == nil ? 0.4 : 1)
                .accessibilityIdentifier("duel.ready")
        }
    }

    private var pass: some View {
        page {
            Spacer(minLength: 40)
            Image(systemName: "iphone.and.arrow.forward")
                .font(.system(size: 56, weight: .regular))
                .foregroundStyle(InkColor.teacher)
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)
            Text(handwritten: L10n.t("duel.pass", guesser))
                .font(.inkDisplay(32, relativeTo: .largeTitle))
                .foregroundStyle(InkColor.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)
        } footer: {
            Button(handwritten: L10n.t("duel.guess")) {
                guard let word else { return }
                step = .play(GameModel(request: PlayRequest(language: app.language, mode: .duel), word: word, app: app))
            }
            .buttonStyle(.inkPrimary)
            .accessibilityIdentifier("duel.guess")
        }
    }

    private func play(_ model: GameModel) -> some View {
        GameScreen(model: model, close: { dismiss() })
            // Over the keyboard, which is done: the drawing and the word stay where they are.
            .overlay(alignment: .bottom) {
                if model.isOver {
                    Button(handwritten: L10n.t(turns.isEmpty ? "duel.swap" : "duel.verdict")) { finishTurn(model) }
                        .buttonStyle(.inkPrimary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(InkColor.desk.ignoresSafeArea(edges: .bottom))
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .accessibilityIdentifier("duel.next")
                }
            }
            .animation(.easeOut(duration: 0.25), value: model.isOver)
    }

    private var verdict: some View {
        page {
            Spacer(minLength: 24)
            RubberStamp(text: winner.map { L10n.t("duel.wins", $0) } ?? L10n.t("duel.draw"), color: winner == nil ? InkColor.teacher : InkColor.correct)
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("duel.winner")
            VStack(spacing: 0) {
                ForEach([1, 2], id: \.self) { player in
                    let turn = turns[player == 2 ? 0 : 1]
                    HStack {
                        Text(handwritten: L10n.t("duel.player", player)).font(.inkDisplay(24, relativeTo: .title3))
                        Spacer()
                        Text(L10n.t(turn.solved ? "duel.solvedLine" : "duel.lostLine", turn.mistakes)).font(.inkUI(14, relativeTo: .callout))
                    }
                    .foregroundStyle(InkColor.ink)
                    .padding(.vertical, 12)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.horizontal, 18)
            .inkCard(raised: true)
        } footer: {
            VStack(spacing: 6) {
                Button(handwritten: L10n.t("duel.rematch")) {
                    turns = []
                    draft = ""
                    step = .write
                }
                .buttonStyle(.inkPrimary)
                .accessibilityIdentifier("duel.rematch")
                Button(L10n.t("result.backToDesk")) { dismiss() }
                    .font(.inkUI(14, relativeTo: .callout))
                    .underline()
                    .foregroundStyle(InkColor.ink)
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("duel.done")
            }
        }
    }

    private func page<Content: View, Footer: View>(@ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer) -> some View {
        VStack(spacing: 0) {
            HStack {
                InkIconButton(systemName: "xmark", label: L10n.t("common.close"), identifier: "duel.close") { dismiss() }
                Spacer()
                Overline(text: L10n.t("mode.duel"))
            }
            .padding(.horizontal, InkSpace.screenMargin)
            .padding(.vertical, 8)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) { content() }
                    .padding(.horizontal, InkSpace.screenMargin)
                    .padding(.vertical, 12)
            }
            .scrollDismissesKeyboard(.interactively)
            footer()
                .padding(.horizontal, InkSpace.screenMargin)
                .padding(.vertical, 10)
        }
    }

    // MARK: Rules

    /// The draft as a word, or nil while it is too short, too long or has something the keyboard
    /// lacks. The field itself is never rewritten: that drops letters when typing fast.
    private var draftWord: String? {
        let text = draft.trimmingCharacters(in: .whitespaces).uppercased(with: app.language.locale)
        let alphabet = Set(app.language.alphabet)
        let isSpellable = text.allSatisfy { char in
            // Á and the like are found with their plain key, as in the word lists.
            alphabet.contains(char) || String(char).folding(options: .diacriticInsensitive, locale: nil).first.map(alphabet.contains) == true
        }
        return isSpellable && Rules.duelLetters.contains(text.count) ? text : nil
    }

    private func submit() {
        guard let text = draftWord else { return }
        writing = false
        word = Word(text: text, language: app.language)
        draft = ""
        step = .pass
    }

    private func finishTurn(_ model: GameModel) {
        turns.append(Turn(solved: model.won, mistakes: model.engine.mistakes))
        step = turns.count == 2 ? .verdict : .write
    }

    /// The better guesser, or nil for a draw.
    private var winner: Int? {
        guard turns.count == 2 else { return nil }
        let two = turns[0], one = turns[1]
        if one.solved != two.solved { return one.solved ? 1 : 2 }
        if one.solved && one.mistakes != two.mistakes { return one.mistakes < two.mistakes ? 1 : 2 }
        return nil
    }
}
