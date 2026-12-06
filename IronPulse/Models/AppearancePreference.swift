import SwiftUI

enum AppearancePreference: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    var displayName: String {
        switch self {
        case .system:
            return String(localized: "appearance.system", defaultValue: "Sistema", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
        case .light:
            return String(localized: "appearance.light", defaultValue: "Claro", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
        case .dark:
            return String(localized: "appearance.dark", defaultValue: "Oscuro", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
        }
    }
}
