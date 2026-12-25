//
//  WordNotebookView.swift
//  Ink
//
//  Every word the player has solved in the current language, with its meaning.
//  Read from the sessions, so words solved in earlier versions are here too.
//

import SwiftUI
import SwiftData
import InkData

struct WordNotebookView: View {
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    /// Solved words that are in the word list, newest first, each once. Read when the page opens:
    /// nothing can be solved while it is on screen, and a live @Query here never settles.
    @State private var words: [WordEntry] = []
    @State private var total = 0

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 12) {
                    InkIconButton(systemName: "chevron.left", label: L10n.t("common.back"), identifier: "notebook.back") { dismiss() }
                    Text(handwritten: L10n.t("mode.notebook"))
                        .font(.inkDisplay(32, relativeTo: .largeTitle))
                        .foregroundStyle(InkColor.ink)
                        .accessibilityAddTraits(.isHeader)
                }
                .padding(.bottom, 10)
                if total > 0 {
                    Text(L10n.t("notebook.count", words.count, total))
                        .font(.inkUI(13, weight: .bold, relativeTo: .footnote))
                        .foregroundStyle(InkColor.secondary)
                        .padding(.bottom, 8)
                        .accessibilityIdentifier("notebook.count")
                    if words.isEmpty {
                        TeacherRow(text: L10n.t("notebook.empty"))
                            .padding(.top, 12)
                    }
                }
                ForEach(words, id: \.word) { entry in
                    row(entry)
                }
            }
            .padding(.horizontal, InkSpace.screenMargin)
            .padding(.vertical, 8)
        }
        .notebookPaper(ruled: false)
        .toolbar(.hidden, for: .navigationBar)
        .task {
            let all = await WordRepository.shared.allEntries(app.language)
            words = solved(in: all)
            total = all.count
        }
    }

    private func solved(in all: [WordEntry]) -> [WordEntry] {
        let entries = Dictionary(all.map { ($0.word, $0) }, uniquingKeysWith: { first, _ in first })
        let language = app.language.rawValue
        let wins = FetchDescriptor<GameSession>(
            predicate: #Predicate { $0.isWin && $0.language == language },
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        var seen: Set<String> = []
        return ((try? context.fetch(wins)) ?? []).compactMap { win in
            seen.insert(win.word).inserted ? entries[win.word] : nil
        }
    }

    private func row(_ entry: WordEntry) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                Text(handwritten: entry.word)
                    .font(.inkDisplay(26, relativeTo: .title3))
                    .foregroundStyle(InkColor.inkDrop)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Spacer(minLength: 8)
                Text((GameCategory(rawValue: entry.category) ?? .random).displayName(for: L10n.language))
                    .font(.inkUI(12, relativeTo: .caption))
                    .foregroundStyle(InkColor.secondary)
            }
            Text(entry.definition)
                .font(.inkUI(14, relativeTo: .callout))
                .foregroundStyle(InkColor.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .bottom) { Rectangle().fill(InkColor.ruledLine).frame(height: 1) }
        .accessibilityElement(children: .combine)
    }
}
