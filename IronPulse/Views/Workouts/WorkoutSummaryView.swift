import SwiftUI

struct WorkoutSummaryView: View {
    let log: WorkoutLog
    let catalog: [Exercise]
    let previousLogs: [WorkoutLog]
    let onDone: () -> Void

    private var volumeKg: Double {
        log.completedSets
            .filter(\.isCompleted)
            .reduce(0) { $0 + $1.weightKg * Double($1.repsCompleted) }
    }

    private var completedSets: Int { log.completedSets.filter(\.isCompleted).count }

    private var recordNames: [String] {
        let names = Dictionary(catalog.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        return WorkoutStatsService.personalRecordExerciseIDs(for: log, against: previousLogs)
            .compactMap { names[$0] }
            .sorted()
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: Spacing.lg) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 58))
                    .foregroundStyle(Color.ironAccent)

                Text(title).font(.wwDisplay)
                Text(log.dayTitle)
                    .font(.wwBody)
                    .foregroundStyle(Color.ironTextSecondary)

                HStack(spacing: Spacing.md) {
                    metric(value: UnitSystem.formattedWeight(volumeKg, system: UnitSystem.current), title: volumeTitle)
                    metric(value: "\(completedSets)", title: completedSetsTitle)
                    metric(value: duration, title: durationTitle)
                }

                if !recordNames.isEmpty {
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Label(recordsTitle, systemImage: "trophy.fill")
                            .font(.wwHeadline)
                            .foregroundStyle(Color.ironAccent)
                        Text(recordNames.joined(separator: " · "))
                            .font(.wwBody)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .ironCard()
                }

                Spacer()

                Button(doneTitle, action: onDone)
                    .buttonStyle(PrimarySportButtonStyle())
            }
            .padding()
            .background(Color.ironBackground)
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func metric(value: String, title: String) -> some View {
        VStack(spacing: Spacing.xs) {
            Text(value).font(.wwDataMono(18))
            Text(title).font(.wwCaption).foregroundStyle(Color.ironTextSecondary)
        }
        .frame(maxWidth: .infinity)
        .ironCard()
    }

    private var duration: String {
        guard let endDate = log.endDate else { return "—" }
        return Duration.seconds(endDate.timeIntervalSince(log.startDate))
            .formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    }

    private func localized(_ key: String, _ fallback: String) -> String {
        NSLocalizedString(key, tableName: nil, bundle: AppLanguage.current.bundle, value: fallback, comment: "")
    }

    private var title: String { localized("workout.summary.title", "Sesión completada") }
    private var volumeTitle: String { localized("workout.summary.volume", "Volumen") }
    private var completedSetsTitle: String { localized("workout.summary.sets", "Series") }
    private var durationTitle: String { localized("workout.summary.duration", "Duración") }
    private var recordsTitle: String { localized("workout.summary.records", "Nuevos récords personales") }
    private var doneTitle: String { localized("workout.summary.done", "Listo") }
}
