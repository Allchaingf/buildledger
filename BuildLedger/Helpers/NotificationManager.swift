//
//  NotificationManager.swift
//  BuildLedger
//
//  Thin wrapper over UNUserNotificationCenter for local reminders. No server,
//  no account — only on-device scheduling for task due-dates and permit expiry.
//

import UserNotifications

final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()

    @Published private(set) var authorized = false

    init() { refreshStatus() }

    func refreshStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.authorized = settings.authorizationStatus == .authorized
                    || settings.authorizationStatus == .provisional
            }
        }
    }

    /// Requests permission; calls back with the granted result on the main queue.
    func requestAuthorization(_ completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                DispatchQueue.main.async {
                    self.authorized = granted
                    completion(granted)
                }
            }
    }

    /// Schedules a one-off reminder. Identifier lets us cancel/replace it later.
    func schedule(id: String, title: String, body: String, date: Date) {
        guard date.timeIntervalSinceNow > 0 else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    func cancel(id: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }

    func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    /// Fires a quick confirmation notification (used to prove scheduling works).
    func sendTestPing() {
        let content = UNMutableNotificationContent()
        content.title = "BuildLedger"
        content.body = "Local reminders are active for this project."
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "test-ping", content: content, trigger: trigger))
    }
}
