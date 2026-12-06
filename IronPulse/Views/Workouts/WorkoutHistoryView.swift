import SwiftUI
import SwiftData

struct WorkoutHistoryView: View {
    let profile: UserProfile

    @State private var selectedLog: WorkoutLog?

    private var logs: [WorkoutLog] {
        profile.workoutLogs
            .filter { $0.endDate != nil }
            .sorted { $0.startDate > $1.startDate }
    }

    var body: some View {
        List(logs) { log in
            Button {
                selectedLog = log
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(log.routineName) · \(log.dayTitle)").font(.wwTitle3)
                        Text("\(log.startDate.formatted(date: .abbreviated, time: .shortened)) · \(duration(log))")
                            .font(.wwCaption)
                            .foregroundStyle(Color.ironTextSecondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.wwLabelCaps)
                        .foregroundStyle(Color.ironTextSecondary)
                }
                .padding(.vertical, 4)
            }
            .buttonStyle(.plain)
            .listRowBackground(Color.ironCard)
        }
        .scrollContentBackground(.hidden)
        .background(Color.ironBackground)
        .navigationTitle("Historial")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .navigationDestination(item: $selectedLog) { log in
            ActiveWorkoutView(log: log)
        }
        .overlay {
            if logs.isEmpty {
                ContentUnavailableView(
                    "Sin entrenamientos",
                    systemImage: "clock.arrow.circlepath",
                    description: Text("Los entrenamientos que termines van a aparecer aca.")
                )
            }
        }
    }

    private func duration(_ log: WorkoutLog) -> String {
        guard let endDate = log.endDate else { return "" }
        let minutes = Int(endDate.timeIntervalSince(log.startDate) / 60)
        return String(
            localized: "workout.duration_minutes",
            defaultValue: "\(minutes) min",
            bundle: AppLanguage.current.bundle,
            locale: AppLanguage.current.locale
        )
    }
}

struct WorkoutHistoryView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            WorkoutHistoryView(profile: UserProfile(name: "Preview", age: 30, weightKg: 70, heightCm: 170))
        }
        .preferredColorScheme(.dark)
    }
}
