import Foundation
import SwiftData

@Model
final class HealthWorkout {
    @Attribute(.unique) var healthKitUUID: String
    var startedAt: Date
    var endedAt: Date
    var durationSeconds: Double
    var activityKind: String
    var sourceName: String
    var sourceBundleIdentifier: String
    var activeEnergyKcal: Double?
    var distanceMeters: Double?
    var averageHeartRateBPM: Double?
    var maximumHeartRateBPM: Double?
    var profile: UserProfile?

    init(
        healthKitUUID: String,
        startedAt: Date,
        endedAt: Date,
        durationSeconds: Double,
        activityKind: String,
        sourceName: String,
        sourceBundleIdentifier: String,
        activeEnergyKcal: Double? = nil,
        distanceMeters: Double? = nil,
        averageHeartRateBPM: Double? = nil,
        maximumHeartRateBPM: Double? = nil,
        profile: UserProfile? = nil
    ) {
        self.healthKitUUID = healthKitUUID
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.durationSeconds = durationSeconds
        self.activityKind = activityKind
        self.sourceName = sourceName
        self.sourceBundleIdentifier = sourceBundleIdentifier
        self.activeEnergyKcal = activeEnergyKcal
        self.distanceMeters = distanceMeters
        self.averageHeartRateBPM = averageHeartRateBPM
        self.maximumHeartRateBPM = maximumHeartRateBPM
        self.profile = profile
    }
}

extension HealthWorkout {
    var localizedActivityName: String {
        switch activityKind {
        case "cycling": return String(localized: "health.activity.cycling", defaultValue: "Cycling", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
        case "running": return String(localized: "health.activity.running", defaultValue: "Running", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
        case "strength": return String(localized: "health.activity.strength", defaultValue: "Strength training", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
        case "swimming": return String(localized: "health.activity.swimming", defaultValue: "Swimming", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
        case "walking": return String(localized: "health.activity.walking", defaultValue: "Walking", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
        case "yoga": return String(localized: "health.activity.yoga", defaultValue: "Yoga", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
        default: return String(localized: "health.activity.workout", defaultValue: "Workout", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
        }
    }
}
