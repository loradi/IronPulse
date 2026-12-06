import SwiftUI

struct ExerciseDemoView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let localName: String?
    let remoteURL: URL?

    @State private var endPositionAvailable = false
    @State private var showsEndPosition = false

    init(
        localName: String? = nil,
        remoteURL: URL? = nil
    ) {
        self.localName = localName
        self.remoteURL = remoteURL
    }

    var body: some View {
        Group {
            ZStack {
                Color.ironCardElevated

                if hasDemoSource {
                    GIFImageView(
                        localName: localName,
                        remoteURL: remoteURL,
                        contentMode: .fit
                    )
                    .opacity(showsEndPosition && endPositionAvailable ? 0 : 1)
                } else {
                    Image(systemName: "figure.strengthtraining.traditional")
                        .font(.system(size: 52, weight: .medium))
                        .foregroundStyle(Color.ironTextSecondary)
                }

                if let endPositionURL = Self.endPositionURL(for: remoteURL) {
                    GIFImageView(
                        remoteURL: endPositionURL,
                        contentMode: .fit,
                        onLoadResult: { endPositionAvailable = $0 }
                    )
                    .opacity(showsEndPosition && endPositionAvailable ? 1 : 0)
                }
            }
            .task(id: animationID) {
                showsEndPosition = false
                guard endPositionAvailable, !reduceMotion else { return }

                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(1.25))
                    guard !Task.isCancelled else { return }
                    withAnimation(.easeInOut(duration: 0.35)) {
                        showsEndPosition.toggle()
                    }
                }
            }
        }
        .clipped()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("exercise.movement_demo"))
    }

    private var animationID: String {
        "\(endPositionAvailable)|\(reduceMotion)|\(remoteURL?.absoluteString ?? "")"
    }

    private var hasDemoSource: Bool {
        remoteURL != nil || !(localName?.isEmpty ?? true)
    }

    static func endPositionURL(for startURL: URL?) -> URL? {
        guard let startURL, startURL.lastPathComponent.lowercased() == "0.jpg" else { return nil }
        return startURL.deletingLastPathComponent().appendingPathComponent("1.jpg")
    }
}
