import Foundation
import UserNotifications

enum WorkoutReminderScheduler {
    private static let prefix = "ironpulse.workout-reminder."

    static func update(for routine: WorkoutRoutine?, enabled: Bool) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let identifiers = pending.map(\.identifier).filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: identifiers)

        guard enabled, let routine else { return }
        let granted = await requestAuthorizationIfNeeded(center: center)
        guard granted else { return }

        for day in routine.days {
            let content = UNMutableNotificationContent()
            content.title = localized("workout.reminder.title", "Tu entrenamiento te espera")
            content.body = String(
                format: localized("workout.reminder.body", "Reserva unos minutos para %@."),
                locale: AppLanguage.current.locale,
                day.title
            )
            content.sound = .default

            var components = DateComponents()
            components.weekday = day.weekday == .sunday ? 1 : day.weekday.rawValue + 1
            components.hour = 18
            components.minute = 0
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            let request = UNNotificationRequest(
                identifier: prefix + day.id.uuidString,
                content: content,
                trigger: trigger
            )
            try? await center.add(request)
        }
    }

    private static func requestAuthorizationIfNeeded(center: UNUserNotificationCenter) async -> Bool {
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        default:
            return false
        }
    }

    private static func localized(_ key: String, _ fallback: String) -> String {
        NSLocalizedString(key, tableName: nil, bundle: AppLanguage.current.bundle, value: fallback, comment: "")
    }
}
