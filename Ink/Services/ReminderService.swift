//
//  ReminderService.swift
//  Ink
//
//  An optional note about the Daily Exam, once a day, on the device only.
//  Off until the player turns it on. Seven days are planned ahead and planned
//  again on every visit, so a player who leaves hears from us for a week and
//  then no more.
//

import Foundation
import InkEngine
import UserNotifications

@MainActor
enum ReminderService {
    static let onKey = "dailyReminder"
    /// Minutes after midnight.
    static let timeKey = "dailyReminderTime"
    static let defaultTime = 19 * 60

    static var isOn: Bool { UserDefaults.standard.bool(forKey: onKey) }
    static var time: Int { UserDefaults.standard.object(forKey: timeKey) as? Int ?? defaultTime }

    /// Asks for permission if needed. False when the player, or iOS Settings, says no.
    static func turnOn(app: AppState) async -> Bool {
        let allowed = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
        UserDefaults.standard.set(allowed, forKey: onKey)
        plan(app: app)
        return allowed
    }

    static func turnOff(app: AppState) {
        UserDefaults.standard.set(false, forKey: onKey)
        plan(app: app)
    }

    static func plan(app: AppState, now: Date = Date()) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: (0..<7).map(identifier))
        guard isOn else { return }
        let calendar = Calendar.current
        for offset in 0..<7 {
            if offset == 0 && app.todaysDaily != nil { continue }
            guard let day = calendar.date(byAdding: .day, value: offset, to: now) else { continue }
            var parts = calendar.dateComponents([.year, .month, .day], from: day)
            parts.hour = time / 60
            parts.minute = time % 60
            guard let date = calendar.date(from: parts), date > now else { continue }
            let content = UNMutableNotificationContent()
            content.title = L10n.dailyTitle(app.schedule.number(for: date))
            content.body = L10n.t("remind.line.\(offset % 3 + 1)")
            content.sound = .default
            center.add(UNNotificationRequest(identifier: identifier(offset), content: content, trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
        }
    }

    private static func identifier(_ offset: Int) -> String { "daily-\(offset)" }
}
