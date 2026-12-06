import ActivityKit
import SwiftUI
import WidgetKit

@main
struct IronPulseLiveActivityBundle: WidgetBundle {
    var body: some Widget {
        WorkoutLiveActivity()
    }
}

private struct WorkoutLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutLiveActivityAttributes.self) { context in
            HStack(spacing: 12) {
                Image(systemName: "figure.strengthtraining.traditional")
                    .foregroundStyle(.green)

                VStack(alignment: .leading, spacing: 3) {
                    Text(context.attributes.title)
                        .font(.caption)
                        .lineLimit(1)
                    Text(context.state.currentExerciseName)
                        .font(.headline)
                        .lineLimit(1)
                }

                Spacer()

                elapsedTime(from: context.attributes.startedAt)
                    .font(.headline.monospacedDigit())
            }
            .padding(.horizontal)
            .activityBackgroundTint(.black)
            .activitySystemActionForegroundColor(.green)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "figure.strengthtraining.traditional")
                        .foregroundStyle(.green)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    elapsedTime(from: context.attributes.startedAt)
                        .font(.headline.monospacedDigit())
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(context.state.currentExerciseName)
                            .font(.headline)
                            .lineLimit(1)
                        Text("\(context.state.completedSets)/\(context.state.totalSets)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            } compactLeading: {
                Image(systemName: "figure.strengthtraining.traditional")
                    .foregroundStyle(.green)
            } compactTrailing: {
                elapsedTime(from: context.attributes.startedAt)
                    .font(.caption2.monospacedDigit())
                    .frame(width: 42)
            } minimal: {
                Image(systemName: "timer")
                    .foregroundStyle(.green)
            }
            .widgetURL(URL(string: "ironpulse://workout/\(context.attributes.workoutID.uuidString)"))
            .keylineTint(.green)
        }
    }

    private func elapsedTime(from startDate: Date) -> Text {
        Text(timerInterval: startDate...Date.distantFuture, countsDown: false)
    }
}
