import SwiftUI
import SwiftData

struct MainTabView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Bindable var profile: UserProfile
    let healthImporter: HealthKitProfileImporter
    var onSwitchProfile: () -> Void
    @AppStorage("workoutRemindersEnabled") private var workoutRemindersEnabled = false

    var body: some View {
        TabView {
            NavigationStack {
                DashboardView(profile: profile)
            }
            .tabItem { Label(tabTitle("tab.dashboard", "Dashboard"), systemImage: "square.grid.2x2") }

            NavigationStack {
                RoutineTabView(profile: profile)
            }
            .tabItem { Label(tabTitle("tab.routine", "Rutina"), systemImage: "list.bullet.clipboard") }

            NavigationStack {
                ExerciseListView(profile: profile)
            }
            .tabItem { Label(tabTitle("tab.exercises", "Ejercicios"), systemImage: "figure.strengthtraining.traditional") }

            NavigationStack {
                HealthStatisticsView(profile: profile, healthImporter: healthImporter)
            }
            .tabItem { Label(statisticsTabTitle, systemImage: "chart.bar.xaxis") }

            NavigationStack {
                ProfileDetailView(profile: profile, healthImporter: healthImporter, onSwitchProfile: onSwitchProfile)
            }
            .tabItem { Label(tabTitle("tab.profile", "Perfil"), systemImage: "gearshape") }
        }
        .tint(Color.ironAccent)
        .onAppear {
            healthImporter.observeWorkouts(onChange: synchronizeHealthWorkouts)
            synchronizeHealthWorkouts()
            Task {
                await WorkoutReminderScheduler.update(for: profile.activeRoutine, enabled: workoutRemindersEnabled)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            healthImporter.observeWorkouts(onChange: synchronizeHealthWorkouts)
            synchronizeHealthWorkouts()
        }
    }

    private func synchronizeHealthWorkouts() {
        Task {
            do {
                _ = try await healthImporter.syncWorkouts(for: profile, in: modelContext)
                try modelContext.save()
            } catch {
                // La sincronización automática no debe interrumpir la app. El botón de
                // estadísticas muestra los errores y permite volver a autorizar Salud.
            }
        }
    }

    private var statisticsTabTitle: String {
        String(
            localized: "tab.statistics",
            defaultValue: "Statistics",
            bundle: AppLanguage.current.bundle,
            locale: AppLanguage.current.locale
        )
    }

    private func tabTitle(_ key: String, _ fallback: String) -> String {
        NSLocalizedString(
            key,
            tableName: nil,
            bundle: AppLanguage.current.bundle,
            value: fallback,
            comment: ""
        )
    }
}
