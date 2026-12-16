import Foundation
import UserNotifications

/// Schedules the weekly "check your foods" local notification.
/// No capability toggle is needed for local notifications.
enum ReminderManager {
    static let identifier = "plate.weekly-checkin"

    /// Asks for permission if needed. Returns whether notifications are allowed.
    static func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .denied:
            return false
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .badge])) ?? false
        @unknown default:
            return false
        }
    }

    /// Schedules (or reschedules) the weekly reminder.
    /// - Parameter weekday: 1 = Sunday … 7 = Saturday (Calendar convention).
    /// - Returns: false if notifications aren't allowed.
    @discardableResult
    static func scheduleWeekly(weekday: Int, hour: Int, minute: Int = 0) async -> Bool {
        guard await requestPermission() else { return false }

        let content = UNMutableNotificationContent()
        content.title = "Weekly food check-in"
        content.body = "If you'd like, take a minute to look over your foods. Nothing you have to do."
        // No sound: keep it low-stimulation.

        var components = DateComponents()
        components.weekday = weekday
        components.hour = hour
        components.minute = minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)

        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        do {
            try await center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
            return true
        } catch {
            return false
        }
    }

    static func cancel() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
    }
}
