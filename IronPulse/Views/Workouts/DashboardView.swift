import SwiftUI
import SwiftData
import Charts

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var profile: UserProfile
    @Query private var catalog: [Exercise]

    @State private var activeLog: WorkoutLog?

    private var todaysDay: RoutineDay? {
        profile.activeRoutine?.days.first { $0.weekday == Weekday.today() }
    }

    private var trainedExercises: [Exercise] {
        let trainedIds = Set(
            profile.workoutLogs
                .filter { $0.endDate != nil }
                .flatMap { $0.completedSets.filter(\.isCompleted).map(\.exerciseId) }
        )
        return catalog.filter { trainedIds.contains($0.id) }.sorted { $0.name < $1.name }
    }

    private var leanMassEntries: [HealthSnapshot] {
        profile.healthSnapshots
            .filter { $0.leanBodyMassKg != nil }
            .sorted { $0.capturedAt < $1.capturedAt }
    }

    private var currentStreak: Int {
        guard let routine = profile.activeRoutine else { return 0 }
        let scheduledWeekdays = Set(routine.days.map(\.weekday))
        return WorkoutStatsService.currentStreak(scheduledWeekdays: scheduledWeekdays, logs: profile.workoutLogs)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                header
                weekStrip
                todaysCard
                recoveryCard
                metricsRow
                progressChart
                leanMassCard
                exerciseProgressSection
                historyLink
            }
            .padding()
        }
        .scrollContentBackground(.hidden)
        .background(Color.ironBackground)
        .navigationTitle(profile.name)
        .navigationDestination(item: $activeLog) { log in
            ActiveWorkoutView(log: log)
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 6) {
                Text(profile.name).font(.wwHeadline)
                Text("\(profile.experienceLevel.displayName) • \(profile.primaryGoal.displayName)")
                    .font(.wwBody)
                    .foregroundStyle(Color.ironTextSecondary)
            }

            Spacer()

            EditableAvatarView(profile: profile, size: 56)
        }
        .ironCard()
    }

    private var weekStrip: some View {
        let statuses = WorkoutStatsService.weekStrip(
            scheduledWeekdays: Set((profile.activeRoutine?.days ?? []).map(\.weekday)),
            logs: profile.workoutLogs
        )

        return HStack(spacing: Spacing.xs) {
            ForEach(statuses, id: \.weekday) { entry in
                VStack(spacing: 4) {
                    Text(entry.weekday.shortDisplayName)
                        .font(.wwLabelCaps)
                        .foregroundStyle(Color.ironTextSecondary)

                    ZStack {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(entry.status == .completed ? Color.ironAccent : Color.ironCard)
                            .frame(height: 44)

                        if entry.status == .completed {
                            Image(systemName: "checkmark")
                                .foregroundStyle(Color.ironBackground)
                        } else if entry.status == .pending {
                            Circle()
                                .fill(Color.ironTextSecondary)
                                .frame(width: 8, height: 8)
                        }
                    }
                    .overlay {
                        if entry.isToday {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(Color.ironAccent, lineWidth: 2)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var todaysCard: some View {
        if profile.activeRoutine == nil {
            ContentUnavailableView(
                translated("Sin rutina activa"),
                systemImage: "bolt.slash",
                description: Text(translated("Genera una rutina automatica o arma la tuya desde la tab Rutina."))
            )
        } else if let day = todaysDay {
            VStack(alignment: .leading, spacing: 12) {
                Text(todayTitle(day.title)).font(.wwHeadline)
                ForEach(day.exercises.sorted { $0.orderIndex < $1.orderIndex }) { ex in
                    HStack(spacing: 6) {
                        Text(ex.exercise.name)
                            .font(.wwBody)
                            .foregroundStyle(Color.ironTextSecondary)
                        if MovementProfileCatalog.profile(forExerciseID: ex.exercise.id) != nil {
                            SmartAssistantBadge()
                        }
                    }
                }
                if let completedLog = WorkoutStatsService.todaysCompletedLog(logs: profile.workoutLogs) {
                    Text(completedTodayLabel)
                        .font(.wwBody)
                        .foregroundStyle(Color.ironAccent)
                    Button(viewSummaryLabel) {
                        activeLog = completedLog
                    }
                    .buttonStyle(PrimarySportButtonStyle())
                } else {
                    Button(translated("Iniciar ejercicios"), action: startTodaysSession)
                        .buttonStyle(PrimarySportButtonStyle())
                }
            }
            .ironCard()
        } else {
            VStack(alignment: .leading, spacing: 6) {
                Text(translated("Descanso hoy")).font(.wwHeadline)
                Text(translated("Hoy no hay ningun dia de la rutina asignado."))
                    .font(.wwBody)
                    .foregroundStyle(Color.ironTextSecondary)
            }
            .ironCard()
        }
    }

    private var metricsRow: some View {
        HStack {
            metric(String(localized: "dashboard.metric_volumen", defaultValue: "Volumen", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale), UnitSystem.formattedWeight(WorkoutStatsService.totalVolumeKg(profile.workoutLogs), system: UnitSystem.current))
            Spacer()
            metric(String(localized: "dashboard.metric_entrenamientos", defaultValue: "Entrenamientos", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale), "\(WorkoutStatsService.workoutCount(profile.workoutLogs))")
            Spacer()
            metric(String(localized: "dashboard.metric_racha", defaultValue: "Racha", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale), diasLabel(currentStreak))
        }
        .ironCard()
    }

    private var recoveryCard: some View {
        let groups = RecoveryStatusService.recentlyTrainedMuscleGroups(
            in: profile.workoutLogs,
            catalog: catalog
        )
        return VStack(alignment: .leading, spacing: 6) {
            Label(recoveryTitle, systemImage: "heart.text.square")
                .font(.wwHeadline)
            if groups.isEmpty {
                Text(recoveryReadyTitle)
                    .font(.wwBody)
                    .foregroundStyle(Color.ironAccent)
            } else {
                Text(recoveryRecentTitle(groups.map(\.displayName).joined(separator: ", ")))
                    .font(.wwBody)
                    .foregroundStyle(Color.ironTextSecondary)
                Text(recoveryTipTitle)
                    .font(.wwCaption)
                    .foregroundStyle(Color.ironTextSecondary)
            }
        }
        .ironCard()
    }

    private func metric(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value).font(.wwDataMono(22))
            Text(title).font(.wwCaption).foregroundStyle(Color.ironTextSecondary)
        }
    }

    private var progressChart: some View {
        let points = WorkoutStatsService.dailyVolume(profile.workoutLogs)
        return VStack(alignment: .leading, spacing: 8) {
            Text(translated("Progreso (30 dias)")).font(.wwHeadline)
            Chart(points, id: \.date) { point in
                AreaMark(x: .value(dayAxisLabel, point.date), y: .value(volumeAxisLabel, point.volumeKg))
                    .foregroundStyle(Color.ironAccent.opacity(0.2))
                LineMark(x: .value(dayAxisLabel, point.date), y: .value(volumeAxisLabel, point.volumeKg))
                    .foregroundStyle(Color.ironAccent)
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: 15))
            }
            .frame(height: 140)
            // Sin esto el Chart se traga TODOS los toques de la pantalla (botones y
            // NavigationLinks incluidos), no solo los suyos. El grafico es decorativo.
            .allowsHitTesting(false)
        }
        .ironCard()
    }

    @ViewBuilder
    private var leanMassCard: some View {
        if leanMassEntries.count >= 2,
           let firstValue = leanMassEntries.first?.leanBodyMassKg,
           let lastValue = leanMassEntries.last?.leanBodyMassKg {
            let system = UnitSystem.current
            let deltaKg = lastValue - firstValue
            let displayValue = system == .metric ? lastValue : UnitSystem.kgToLbs(lastValue)
            let displayDelta = system == .metric ? deltaKg : UnitSystem.kgToLbs(deltaKg)
            let unitSuffix = system == .metric ? "kg" : "lbs"
            VStack(alignment: .leading, spacing: 4) {
                Text(translated("Masa magra")).font(.wwHeadline)
                Text(leanMassChangeText(value: displayValue, delta: displayDelta, unit: unitSuffix))
                    .font(.wwBody)
                    .foregroundStyle(Color.ironTextSecondary)
            }
            .ironCard()
        }
    }

    @ViewBuilder
    private var exerciseProgressSection: some View {
        if !trainedExercises.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(translated("Progreso por ejercicio")).font(.wwHeadline)
                ForEach(trainedExercises) { exercise in
                    NavigationLink {
                        ExerciseProgressView(profile: profile, exercise: exercise)
                    } label: {
                        HStack {
                            Text(exercise.name)
                            Spacer()
                            Image(systemName: "chevron.right")
                        }
                        .font(.wwBody)
                        .foregroundStyle(Color.ironTextSecondary)
                    }
                }
            }
            .ironCard()
        }
    }

    private var historyLink: some View {
        NavigationLink {
            WorkoutHistoryView(profile: profile)
        } label: {
            HStack {
                Text(translated("Ver historial de entrenamientos"))
                Spacer()
                Image(systemName: "chevron.right")
            }
            .font(.wwCaption)
            .foregroundStyle(Color.ironAccent)
            .padding()
            .background(Color.ironCard)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private func startTodaysSession() {
        guard let routine = profile.activeRoutine, let day = todaysDay else { return }
        activeLog = WorkoutLogGenerator.startSession(for: day, routineName: routine.name, profile: profile, in: modelContext)
    }

    private var completedTodayLabel: String {
        String(localized: "dashboard.today_completed", defaultValue: "Completado hoy", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private func translated(_ key: String) -> String {
        NSLocalizedString(
            key,
            tableName: nil,
            bundle: AppLanguage.current.bundle,
            value: key,
            comment: ""
        )
    }

    private func todayTitle(_ day: String) -> String {
        String(format: translated("Hoy: %@"), locale: AppLanguage.current.locale, day)
    }

    private var viewSummaryLabel: String {
        String(localized: "dashboard.view_summary", defaultValue: "Ver resumen", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private var recoveryTitle: String {
        String(localized: "recovery.title", defaultValue: "Recuperación", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private var recoveryReadyTitle: String {
        String(localized: "recovery.ready", defaultValue: "Listo para entrenar", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private func recoveryRecentTitle(_ groups: String) -> String {
        String(
            format: String(localized: "recovery.recent", defaultValue: "Entrenado en las últimas 48 h: %@", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale),
            locale: AppLanguage.current.locale,
            groups
        )
    }

    private var recoveryTipTitle: String {
        String(localized: "recovery.tip", defaultValue: "Considera otro grupo muscular hoy.", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private var dayAxisLabel: String {
        String(localized: "Dia", defaultValue: "Día", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private var volumeAxisLabel: String {
        String(localized: "Volumen", defaultValue: "Volumen", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private func leanMassChangeText(value: Double, delta: Double, unit: String) -> String {
        let format = String(
            localized: "dashboard.lean_mass_change",
            defaultValue: "%.1f %@ (%@%.1f %@ desde que empezaste)",
            bundle: AppLanguage.current.bundle,
            locale: AppLanguage.current.locale
        )
        return String(
            format: format,
            locale: AppLanguage.current.locale,
            value,
            unit,
            delta >= 0 ? "+" : "",
            delta,
            unit
        )
    }
}

struct DashboardView_Previews: PreviewProvider {
    static var previews: some View {
        Text("Dashboard")
            .preferredColorScheme(.dark)
    }
}
