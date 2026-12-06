import SwiftUI

struct WorkoutTimerBanner: View {
    let startedAt: Date

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "timer")
                .foregroundStyle(Color.ironAccent)
                .accessibilityHidden(true)

            Text(title)
                .font(.wwCaption)
                .foregroundStyle(Color.ironTextSecondary)

            Spacer()

            Text(timerInterval: startedAt...Date.distantFuture, countsDown: false)
                .font(.wwHeadline.monospacedDigit())
                .foregroundStyle(Color.ironTextPrimary)
                .accessibilityLabel(Text(title))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.ironCard)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.ironBorder, lineWidth: 1)
        }
    }

    private var title: String {
        String(
            localized: "workout.timer.title",
            defaultValue: "Tiempo de entrenamiento",
            bundle: AppLanguage.current.bundle,
            locale: AppLanguage.current.locale
        )
    }
}
