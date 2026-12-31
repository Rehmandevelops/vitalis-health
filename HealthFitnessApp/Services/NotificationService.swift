// NotificationService.swift — local reminder notifications.
// Permission is requested only when the user turns a reminder on.

import Foundation
import UserNotifications

enum NotificationService {
    static func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        do {
            return try await center.requestAuthorization(options: [.alert, .sound])
        } catch {
            return false
        }
    }

    static func schedule(_ reminder: Reminder) {
        let center = UNUserNotificationCenter.current()
        let identifier = "vitalis-\(reminder.id.uuidString)"
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        guard reminder.enabled else { return }
        let content = UNMutableNotificationContent()
        content.title = "Vitalis"
        content.body = reminder.title
        content.sound = .default
        var components = DateComponents()
        components.hour = reminder.hour
        components.minute = reminder.minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: components,
                                                    repeats: true)
        let request = UNNotificationRequest(identifier: identifier,
                                            content: content, trigger: trigger)
        center.add(request)
    }

    static func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
}
