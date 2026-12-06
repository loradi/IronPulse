import Foundation

enum WorkoutExportService {
    static func makeCSV(for profile: UserProfile) throws -> URL {
        var rows = [
            ["date", "routine", "day", "exercise_id", "set", "weight_kg", "reps", "rir", "rest_seconds"].joined(separator: ",")
        ]

        for log in profile.workoutLogs.filter({ $0.endDate != nil }).sorted(by: { $0.startDate > $1.startDate }) {
            for set in log.completedSets.filter(\.isCompleted).sorted(by: { $0.setIndex < $1.setIndex }) {
                rows.append([
                    iso8601.string(from: log.startDate),
                    escaped(log.routineName),
                    escaped(log.dayTitle),
                    escaped(set.exerciseId),
                    String(set.setIndex + 1),
                    String(format: "%.1f", locale: Locale(identifier: "en_US_POSIX"), set.weightKg),
                    String(set.repsCompleted),
                    set.repsInReserve.map(String.init) ?? "",
                    String(set.restSeconds)
                ].joined(separator: ","))
            }
        }

        let safeName = profile.name
            .folding(options: .diacriticInsensitive, locale: .current)
            .replacingOccurrences(of: "[^A-Za-z0-9]+", with: "-", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: "-"))
        let filename = "iron-pulse-\(safeName.isEmpty ? "workouts" : safeName)-\(dateStamp.string(from: Date())).csv"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        guard let data = rows.joined(separator: "\n").data(using: .utf8) else {
            throw CocoaError(.fileWriteUnknown)
        }
        try data.write(to: url, options: .atomic)
        return url
    }

    private static let iso8601 = ISO8601DateFormatter()
    private static let dateStamp: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static func escaped(_ value: String) -> String {
        "\"\(value.replacingOccurrences(of: "\"", with: "\"\""))\""
    }
}
