import SwiftUI
import UIKit

func diasLabel(_ count: Int) -> String {
    if count == 1 {
        return String(localized: "dias_label.singular", defaultValue: "\(count) dia", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    } else {
        return String(localized: "dias_label.plural", defaultValue: "\(count) dias", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }
}

extension Color {
    init(hex: String) {
        let sanitizedHex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: sanitizedHex).scanHexInt64(&value)

        let alpha: UInt64
        let red: UInt64
        let green: UInt64
        let blue: UInt64

        switch sanitizedHex.count {
        case 3:
            alpha = 255
            red = (value >> 8) * 17
            green = (value >> 4 & 0xF) * 17
            blue = (value & 0xF) * 17
        case 6:
            alpha = 255
            red = value >> 16
            green = value >> 8 & 0xFF
            blue = value & 0xFF
        case 8:
            alpha = value >> 24
            red = value >> 16 & 0xFF
            green = value >> 8 & 0xFF
            blue = value & 0xFF
        default:
            alpha = 255
            red = 0
            green = 0
            blue = 0
        }

        self.init(
            .sRGB,
            red: Double(red) / 255,
            green: Double(green) / 255,
            blue: Double(blue) / 255,
            opacity: Double(alpha) / 255
        )
    }

    private static func adaptive(dark: String, light: String) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }

    static let ironAccent = adaptive(dark: "CAF300", light: "4D7C0F")
    static let ironDanger = Color(hex: "FF3300")
    static let neonGreen = ironAccent
    static let neonOrange = ironDanger

    static let ironBackground = adaptive(dark: "121317", light: "F5F5F7")
    static let ironCard = adaptive(dark: "1E1F23", light: "FFFFFF")
    static let ironCardElevated = adaptive(dark: "292A2E", light: "E9E9ED")
    static let ironBorder = adaptive(dark: "343539", light: "D1D1D6")
    static let ironTextPrimary = adaptive(dark: "E3E2E7", light: "1D1D1F")
    static let ironTextSecondary = adaptive(dark: "9A9E86", light: "5F6368")
}

private extension UIColor {
    convenience init(hex: String) {
        let sanitized = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: sanitized).scanHexInt64(&value)
        self.init(
            red: CGFloat((value >> 16) & 0xFF) / 255,
            green: CGFloat((value >> 8) & 0xFF) / 255,
            blue: CGFloat(value & 0xFF) / 255,
            alpha: 1
        )
    }
}

enum CornerRadius {
    static let card: CGFloat = 16
    static let button: CGFloat = 16
    static let chip: CGFloat = .infinity
}

enum Spacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 16
    static let lg: CGFloat = 24
}

private struct IronCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(Spacing.md)
            .background(Color.ironCard)
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous)
                    .stroke(Color.ironBorder, lineWidth: 1)
            }
    }
}

extension View {
    func ironCard() -> some View {
        modifier(IronCardModifier())
    }
}

struct PrimarySportButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.wwHeadline)
            .foregroundStyle(Color.ironBackground)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.ironAccent.opacity(isEnabled ? (configuration.isPressed ? 0.72 : 1) : 0.35))
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.button, style: .continuous))
    }
}

extension Font {
    static var wwDisplay: Font { .custom("Inter-ExtraBold", size: 32, relativeTo: .largeTitle) }
    static var wwHeadline: Font { .custom("Inter-Bold", size: 24, relativeTo: .title2) }
    static var wwTitle3: Font { .custom("Inter-Bold", size: 18, relativeTo: .title3) }
    static var wwBody: Font { .custom("Inter-Regular", size: 16, relativeTo: .body) }
    static var wwCaption: Font { .custom("Inter-Regular", size: 13, relativeTo: .caption) }
    static var wwLabelCaps: Font { .custom("Inter-Bold", size: 12, relativeTo: .caption2) }

    static func wwDataMono(_ size: CGFloat = 20) -> Font {
        .custom("JetBrainsMono-Medium", size: size, relativeTo: .body)
    }
}

enum HapticFeedback {
    static func setCompleted() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    static func restFinished() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}
