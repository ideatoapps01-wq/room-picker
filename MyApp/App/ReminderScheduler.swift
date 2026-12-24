import Foundation
import UserNotifications

/// Local notifications: the optional daily reminder and the "time's up"
/// nudge. Nothing is sent to a server.
///
/// The daily reminder is scheduled as one-off notifications for the next
/// 7 days (not a repeating one), so today's can be skipped once the user
/// has already done a reset. It's rescheduled every time the app opens.
enum ReminderScheduler {
    static let enabledKey = "reminderEnabled"
    static let minutesKey = "reminderMinutes"
    /// 6:00 pm.
    static let defaultMinutes = 18 * 60

    private static let dailyPrefix = "daily-"
    private static let timerID = "timer-end"
    private static var center: UNUserNotificationCenter { .current() }

    /// Asks permission. Only called when the user turns the reminder on.
    static func requestPermission() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func isAuthorized() async -> Bool {
        let status = await center.notificationSettings().authorizationStatus
        return status == .authorized || status == .provisional
    }

    /// Replaces the next 7 days of reminders.
    static func reschedule(enabled: Bool, minutes: Int, nextRoom: RoomType, didResetToday: Bool,
                           now: Date = .now, calendar: Calendar = .current) async {
        let pending = await center.pendingNotificationRequests()
        center.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix(dailyPrefix) })

        guard enabled, await isAuthorized() else { return }

        let content = UNMutableNotificationContent()
        content.title = String(localized: "Room Reset")
        // About the room, never about losing a streak (PLAN.md §9a).
        let room = String(localized: nextRoom.title).lowercased()
        content.body = String(localized: "Got 10 minutes? Your \(room) is up next.")
        content.sound = .default

        let today = calendar.startOfDay(for: now)
        for offset in 0..<7 {
            if offset == 0 && didResetToday { continue }
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  // Set the clock time directly so daylight-saving days stay right.
                  let fire = calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day),
                  fire > now else { continue }
            let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            let id = dailyPrefix + fire.formatted(.iso8601.year().month().day())
            let request = UNNotificationRequest(identifier: id, content: content,
                                                trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
            try? await center.add(request)
        }
    }

    /// "Ten minutes are up" when the timer ends, if notifications are
    /// already allowed. Never asks for permission itself.
    static func scheduleTimeUp(at date: Date) async {
        guard await isAuthorized() else { return }
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Ten minutes are up")
        content.body = String(localized: "Take your after photo when you're ready.")
        content.sound = .default
        let seconds = date.timeIntervalSinceNow
        guard seconds > 1 else { return }
        let request = UNNotificationRequest(identifier: timerID, content: content,
                                            trigger: UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false))
        try? await center.add(request)
    }

    /// When the next daily reminder will fire, if one is scheduled.
    static func nextReminder() async -> Date? {
        await center.pendingNotificationRequests()
            .filter { $0.identifier.hasPrefix(dailyPrefix) }
            .compactMap { ($0.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate() }
            .min()
    }

    static func cancelTimeUp() {
        center.removePendingNotificationRequests(withIdentifiers: [timerID])
    }
}

/// Lets reminders and the time-up nudge show as banners even while
/// Room Reset is open. Without this, iOS hides them in the foreground.
final class NotificationPresenter: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationPresenter()

    /// Call once at launch. The center keeps a weak reference, so
    /// `shared` keeps it alive.
    static func install() {
        UNUserNotificationCenter.current().delegate = shared
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async
        -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}
