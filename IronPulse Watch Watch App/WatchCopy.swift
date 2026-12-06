import Foundation

enum WatchCopy {
    static func text(_ spanish: String, _ english: String, _ french: String) -> String {
        let selectedLanguage = UserDefaults.standard.string(forKey: WatchLanguageSync.languageDefaultsKey)
            ?? Locale.current.language.languageCode?.identifier

        return switch selectedLanguage {
        case "es": spanish
        case "fr": french
        default: english
        }
    }
}
