//
//  IronPulseApp.swift
//  IronPulse
//
//  Created by Diego on 2026-07-21.
//

import SwiftUI
import SwiftData
import UserNotifications

@main
struct IronPulseApp: App {
    init() {
        UNUserNotificationCenter.current().delegate = RestNotificationDelegate.shared
        WatchLanguageSync.shared.activate(language: AppLanguage.current.rawValue)
    }

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            UserProfile.self,
            HealthSnapshot.self,
            HealthWorkout.self,
            Exercise.self,
            WorkoutRoutine.self,
            RoutineDay.self,
            RoutineExercise.self,
            WorkoutLog.self,
            SetLog.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            let container = try ModelContainer(for: schema, configurations: [modelConfiguration])
            ExerciseDatabaseSeeder.seedIfNeeded(context: container.mainContext)
            return container
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    @AppStorage("appLanguage") private var appLanguageRaw: String = AppLanguage.current.rawValue
    @AppStorage("unitSystem") private var unitSystemRaw: String = UnitSystem.metric.rawValue
    @AppStorage("appearancePreference") private var appearanceRaw: String = AppearancePreference.system.rawValue

    private var appearance: AppearancePreference {
        AppearancePreference(rawValue: appearanceRaw) ?? .system
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.locale, (AppLanguage(rawValue: appLanguageRaw) ?? .spanish).locale)
                .preferredColorScheme(appearance.colorScheme)
                .onChange(of: appLanguageRaw) { _, language in
                    WatchLanguageSync.shared.send(language: language)
                }
        }
        .modelContainer(sharedModelContainer)
    }
}
