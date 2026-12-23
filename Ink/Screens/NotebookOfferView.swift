//
//  NotebookOfferView.swift
//  Ink
//
//  What the full notebook adds, what stays free, the price. Shown only when
//  the player opens something outside the free part, or from Settings.
//

import SwiftUI
import StoreKit
import InkEngine

struct NotebookOfferView: View {
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss

    private var store: PurchaseStore { app.store }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top) {
                    Text(handwritten: L10n.t("offer.title"))
                        .font(.inkDisplay(36, relativeTo: .largeTitle))
                        .foregroundStyle(InkColor.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityAddTraits(.isHeader)
                    InkIconButton(systemName: "xmark", label: L10n.t("common.close"), identifier: "offer.close") { dismiss() }
                }
                TeacherRow(text: L10n.t(store.access.isFull ? "offer.thanks" : "offer.teacher"), mood: store.access.isFull ? .pleased : .calm)
                contents
                Text(L10n.t("offer.free"))
                    .font(.inkUI(14, relativeTo: .callout))
                    .foregroundStyle(InkColor.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(InkSpace.screenMargin)
        }
        .safeAreaInset(edge: .bottom) {
            footer
                .padding(.horizontal, InkSpace.screenMargin)
                .padding(.top, 12)
                .padding(.bottom, 8)
                .background(InkColor.desk.ignoresSafeArea(edges: .bottom))
        }
        .notebookPaper(ruled: false)
        .preferredColorScheme(app.theme.colorScheme)
        .task { await store.loadProduct() }
    }

    private var contents: some View {
        VStack(alignment: .leading, spacing: 14) {
            item("graduationcap", "offer.semesters")
            item("timer", "offer.blitz")
            item("person.2", "offer.duel")
            item("flame", "offer.levels")
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .inkCard(raised: true)
    }

    private func item(_ symbol: String, _ key: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .frame(width: 26)
                .accessibilityHidden(true)
            Text(L10n.t(key))
                .font(.inkUI(15, relativeTo: .body))
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(InkColor.ink)
    }

    @ViewBuilder
    private var footer: some View {
        VStack(spacing: 8) {
            if store.access.isFull {
                Button(handwritten: L10n.t("offer.done")) { dismiss() }
                    .buttonStyle(.inkPrimary)
                    .accessibilityIdentifier("offer.done")
            } else {
                if let message {
                    Text(message)
                        .font(.inkUI(13, relativeTo: .footnote))
                        .foregroundStyle(InkColor.teacher)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("offer.message")
                }
                if let product = store.product {
                    Button(handwritten: L10n.t("offer.buy", product.displayPrice)) { Task { await store.buy() } }
                        .buttonStyle(.inkPrimary)
                        .disabled(store.phase == .buying)
                        .compositingGroup()
                        .opacity(store.phase == .buying ? 0.5 : 1)
                        .accessibilityIdentifier("offer.buy")
                    Text(L10n.t("offer.once"))
                        .font(.inkUI(12, relativeTo: .caption))
                        .foregroundStyle(InkColor.secondary)
                } else if store.phase == .loading {
                    ProgressView().tint(InkColor.ink).frame(minHeight: InkSize.primaryButton)
                } else {
                    Button(handwritten: L10n.t("offer.retry")) { Task { await store.loadProduct() } }
                        .buttonStyle(.inkPrimary)
                        .accessibilityIdentifier("offer.retry")
                }
                Button(L10n.t("offer.restore")) { Task { await store.restore() } }
                    .font(.inkUI(14, relativeTo: .callout))
                    .underline()
                    .foregroundStyle(InkColor.ink)
                    .frame(minHeight: InkSize.minTarget)
                    .disabled(store.phase == .buying)
                    .accessibilityIdentifier("offer.restore")
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var message: String? {
        switch store.phase {
        case .idle, .loading, .buying: nil
        case .pending: L10n.t("offer.pending")
        case .unavailable: L10n.t("offer.unavailable")
        case .failed: L10n.t("offer.failed")
        case .nothingToRestore: L10n.t("offer.nothing")
        }
    }
}
