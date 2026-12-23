//
//  PurchaseStore.swift
//  Ink
//
//  The full notebook: one payment, no subscription. Who has it is decided by
//  AccessRule; this file only asks Apple. The price lives in App Store Connect
//  (and in Ink.storekit for local runs), never in the code.
//

import Foundation
import InkEngine
import Observation
import StoreKit

@MainActor
@Observable
final class PurchaseStore {
    nonisolated static let productID = "com.id.ink.irony.fullnotebook"

    enum Phase: Equatable {
        case idle, loading, buying
        /// Ask to Buy or a bank check: Apple finishes it later.
        case pending
        /// The App Store gave no product, or could not be reached.
        case unavailable
        case failed
        case nothingToRestore
    }

    private(set) var access: Access
    private(set) var product: Product?
    private(set) var phase = Phase.idle

    @ObservationIgnored private var updates: Task<Void, Never>?
    private static let accessKey = "notebookAccess"

    init() {
        // The last known answer, so nobody sees a lock flash while Apple answers.
        access = UserDefaults.standard.string(forKey: Self.accessKey).flatMap(Access.init) ?? .unknown
        #if DEBUG
        // `-access free|early|owned` shows a state without the store.
        if let forced = Self.forcedAccess { access = forced }
        #endif
    }

    #if DEBUG
    private static var forcedAccess: Access? { UserDefaults.standard.string(forKey: "access").flatMap(Access.init) }
    #endif

    /// Call once at launch: listens for purchases finished elsewhere (Ask to Buy, another device,
    /// a refund) and checks what this player has.
    func start() async {
        guard updates == nil else { return }
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result { await transaction.finish() }
                await self?.refresh()
            }
        }
        await refresh()
    }

    func refresh() async {
        var owned = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result, transaction.productID == Self.productID, transaction.revocationDate == nil {
                owned = true
            }
        }
        #if DEBUG
        if let forced = Self.forcedAccess {
            access = owned ? .owned : forced
            return
        }
        #endif
        // The first download never changes, so an early player is asked about once. Without a receipt on
        // the device (simulator, some restored phones) this question opens an Apple Account sign-in.
        if !owned && access == .early { return }
        var firstDownload: Date?
        var isProduction = false
        if !owned, case .verified(let app)? = try? await AppTransaction.shared {
            firstDownload = app.originalPurchaseDate
            isProduction = app.environment == .production
        }
        let answer = AccessRule.access(owned: owned, firstDownload: firstDownload, isProduction: isProduction)
        if answer == .unknown {
            // No answer today. A known early or free player stays what they were; a refund does not.
            if access == .owned { access = .unknown }
            return
        }
        access = answer
        UserDefaults.standard.set(answer.rawValue, forKey: Self.accessKey)
    }

    func loadProduct() async {
        guard product == nil, phase != .loading else { return }
        phase = .loading
        product = try? await Product.products(for: [Self.productID]).first
        phase = product == nil ? .unavailable : .idle
    }

    func buy() async {
        guard let product, phase != .buying else { return }
        phase = .buying
        do {
            switch try await product.purchase() {
            case .success(.verified(let transaction)):
                await transaction.finish()
                await refresh()
                phase = .idle
            case .success(.unverified):
                phase = .failed
            case .pending:
                phase = .pending
            case .userCancelled:
                phase = .idle
            @unknown default:
                phase = .idle
            }
        } catch {
            phase = .failed
        }
    }

    func restore() async {
        guard phase != .buying else { return }
        phase = .buying
        do {
            try await AppStore.sync()
            await refresh()
            phase = access == .owned || access == .early ? .idle : .nothingToRestore
        } catch StoreKitError.userCancelled {
            phase = .idle
        } catch {
            phase = .failed
        }
    }
}
