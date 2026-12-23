//
//  AccessRule.swift
//  InkEngine
//
//  Who has the full notebook. The app is free for everyone who gets it before
//  the cutoff, and stays free for them. Later players get the Daily, the first
//  two semesters and the easier levels, and can buy the rest once.
//

import Foundation

public enum Access: String, Sendable {
    /// Bought the full notebook.
    case owned
    /// Got the app before the cutoff: everything, for good.
    case early
    /// The free part.
    case free
    /// The store has not answered yet. Treated as full: a player offline is never locked out by mistake.
    case unknown

    public var isFull: Bool { self != .free }
}

public enum AccessRule {
    /// The moment 31 December 2026 has ended everywhere on Earth (UTC-12).
    public static let cutoff = Date(timeIntervalSince1970: 1_798_804_800)

    public static let freeSemesters = 2

    /// `firstDownload` is Apple's signed date of the first download with this Apple Account.
    /// Outside production (TestFlight, App Review) that date is made up, so testers and
    /// reviewers always see the free part and the offer.
    public static func access(owned: Bool, firstDownload: Date?, isProduction: Bool) -> Access {
        if owned { return .owned }
        guard let firstDownload else { return .unknown }
        return isProduction && firstDownload < cutoff ? .early : .free
    }
}
