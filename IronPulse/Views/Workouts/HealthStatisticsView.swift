import Charts
import SwiftData
import SwiftUI

struct HealthStatisticsView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var profile: UserProfile
    let healthImporter: HealthKitProfileImporter

    @State private var isSynchronizing = false
    @State private var syncMessage: String?

    private var workouts: [HealthWorkout] {
        profile.healthWorkouts.sorted { $0.startedAt > $1.startedAt }
    }

    private var summary: HealthWorkoutSummary {
        HealthWorkoutStatsService.summary(for: workouts)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.md) {
                syncCard

                if workouts.isEmpty {
                    ContentUnavailableView {
                        Label(emptyTitle, systemImage: "heart.text.square")
                    } description: {
                        Text(emptyDescription)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Spacing.lg)
                } else {
                    summaryGrid
                    activeEnergyChart
                    recentWorkouts
                }
            }
            .padding()
        }
        .scrollContentBackground(.hidden)
        .background(Color.ironBackground)
        .navigationTitle(title)
#if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
#endif
    }

    private var syncCard: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(syncTitle)
                        .font(.wwHeadline)
                    Text(syncDescription)
                        .font(.wwCaption)
                        .foregroundStyle(Color.ironTextSecondary)
                }
                Spacer()
                Image(systemName: "heart.fill")
                    .foregroundStyle(Color.ironAccent)
            }

            Button(action: synchronize) {
                if isSynchronizing {
                    ProgressView()
                } else {
                    Label(syncAction, systemImage: "arrow.triangle.2.circlepath")
                }
            }
            .buttonStyle(PrimarySportButtonStyle())
            .disabled(isSynchronizing)

            if let syncMessage {
                Text(syncMessage)
                    .font(.wwCaption)
                    .foregroundStyle(Color.ironTextSecondary)
            }
        }
        .ironCard()
    }

    private var summaryGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: Spacing.sm) {
            metricCard(value: formattedCalories(summary.activeEnergyKcal), title: caloriesTitle, icon: "flame.fill")
            metricCard(value: formattedDuration(summary.durationSeconds), title: timeTitle, icon: "timer")
            metricCard(value: formattedDistance(summary.distanceMeters), title: distanceTitle, icon: "figure.run")
            metricCard(value: "\(summary.workoutCount)", title: workoutsTitle, icon: "figure.mixed.cardio")
        }
    }

    private func metricCard(value: String, title: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Image(systemName: icon)
                .foregroundStyle(Color.ironAccent)
            Text(value)
                .font(.wwDataMono(21))
            Text(title)
                .font(.wwCaption)
                .foregroundStyle(Color.ironTextSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .ironCard()
    }

    private var activeEnergyChart: some View {
        let points = HealthWorkoutStatsService.dailyActiveEnergy(for: workouts)
        return VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(energyChartTitle)
                .font(.wwHeadline)
            Chart(points, id: \.date) { point in
                BarMark(
                    x: .value(dayAxisTitle, point.date, unit: .day),
                    y: .value(caloriesAxisTitle, point.kilocalories)
                )
                .foregroundStyle(Color.ironAccent.gradient)
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: 7))
            }
            .frame(height: 160)
            .allowsHitTesting(false)
        }
        .ironCard()
    }

    private var recentWorkouts: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(recentTitle)
                .font(.wwHeadline)

            ForEach(workouts.prefix(10)) { workout in
                HStack(spacing: Spacing.sm) {
                    Image(systemName: icon(for: workout.activityKind))
                        .frame(width: 28)
                        .foregroundStyle(Color.ironAccent)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(workout.localizedActivityName)
                            .font(.wwBody)
                        Text("\(workout.startedAt.formatted(date: .abbreviated, time: .shortened)) · \(workout.sourceName)")
                            .font(.wwCaption)
                            .foregroundStyle(Color.ironTextSecondary)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text(formattedCalories(workout.activeEnergyKcal ?? 0))
                            .font(.wwDataMono(14))
                        Text(workoutMetricLine(workout))
                            .font(.wwCaption)
                            .foregroundStyle(Color.ironTextSecondary)
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .ironCard()
    }

    private func synchronize() {
        isSynchronizing = true
        syncMessage = nil

        Task {
            do {
                try await healthImporter.requestAuthorization()
                let result = try await healthImporter.syncWorkouts(for: profile, in: modelContext)
                try modelContext.save()
                syncMessage = syncResultMessage(result)
            } catch {
                syncMessage = error.localizedDescription
            }
            isSynchronizing = false
        }
    }

    private func formattedCalories(_ value: Double) -> String {
        "\(value.formatted(.number.precision(.fractionLength(0)))) kcal"
    }

    private func formattedDuration(_ seconds: Double) -> String {
        Duration.seconds(seconds).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    }

    private func formattedDistance(_ meters: Double) -> String {
        let unit: UnitLength = UnitSystem.current == .metric ? .kilometers : .miles
        let converted = Measurement(value: meters, unit: UnitLength.meters).converted(to: unit)
        return converted.formatted(.measurement(width: .abbreviated, usage: .road))
    }

    private func workoutMetricLine(_ workout: HealthWorkout) -> String {
        var metrics = [formattedDuration(workout.durationSeconds)]
        if let averageHeartRate = workout.averageHeartRateBPM {
            metrics.append("♥ \(averageHeartRate.formatted(.number.precision(.fractionLength(0)))) bpm")
        }
        return metrics.joined(separator: " · ")
    }

    private func icon(for activityKind: String) -> String {
        switch activityKind {
        case "running": "figure.run"
        case "walking": "figure.walk"
        case "cycling": "figure.outdoor.cycle"
        case "swimming": "figure.pool.swim"
        case "strength": "figure.strengthtraining.traditional"
        case "yoga": "figure.yoga"
        default: "figure.mixed.cardio"
        }
    }

    private func syncResultMessage(_ result: HealthWorkoutSyncResult) -> String {
        let format = String(localized: "health.stats.sync_result", defaultValue: "%lld new workouts and %lld updated.", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
        return String(format: format, locale: AppLanguage.current.locale, result.importedCount, result.updatedCount)
    }

    private var title: String { String(localized: "health.stats.title", defaultValue: "Health stats", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale) }
    private var syncTitle: String { String(localized: "health.stats.sync_title", defaultValue: "Apple Health workouts", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale) }
    private var syncDescription: String { String(localized: "health.stats.sync_description", defaultValue: "Calories, duration, distance, and heart rate from supported workout apps.", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale) }
    private var syncAction: String { String(localized: "health.stats.sync_action", defaultValue: "Sync Health", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale) }
    private var emptyTitle: String { String(localized: "health.stats.empty_title", defaultValue: "No health workouts", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale) }
    private var emptyDescription: String { String(localized: "health.stats.empty_description", defaultValue: "Sync Apple Health to see workouts recorded by Apple Watch, Fitness, and compatible apps.", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale) }
    private var caloriesTitle: String { String(localized: "health.stats.calories", defaultValue: "Active calories", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale) }
    private var timeTitle: String { String(localized: "health.stats.time", defaultValue: "Workout time", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale) }
    private var distanceTitle: String { String(localized: "health.stats.distance", defaultValue: "Distance", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale) }
    private var workoutsTitle: String { String(localized: "health.stats.workouts", defaultValue: "Workouts", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale) }
    private var energyChartTitle: String { String(localized: "health.stats.energy_chart", defaultValue: "Active calories · last 30 days", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale) }
    private var recentTitle: String { String(localized: "health.stats.recent", defaultValue: "Recent workouts", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale) }
    private var dayAxisTitle: String { String(localized: "health.stats.day_axis", defaultValue: "Day", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale) }
    private var caloriesAxisTitle: String { String(localized: "health.stats.calories_axis", defaultValue: "Calories", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale) }
}
