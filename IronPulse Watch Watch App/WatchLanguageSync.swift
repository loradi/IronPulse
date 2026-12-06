import Foundation
import WatchConnectivity

final class WatchLanguageSync: NSObject, WCSessionDelegate {
    static let shared = WatchLanguageSync()
    static let didUpdateLanguageNotification = Notification.Name("WatchLanguageSync.didUpdateLanguage")
    static let didUpdateRoutineNotification = Notification.Name("WatchLanguageSync.didUpdateRoutine")
    static let languageDefaultsKey = "watchAppLanguage"
    static let routineDefaultsKey = "watchRoutineSnapshot"

    private override init() {}

    func activate() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
        apply(session.receivedApplicationContext)
    }

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        apply(session.receivedApplicationContext)
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        apply(applicationContext)
    }

    private func apply(_ context: [String: Any]) {
        DispatchQueue.main.async {
            if let language = context["appLanguage"] as? String, ["es", "en", "fr"].contains(language) {
                UserDefaults.standard.set(language, forKey: Self.languageDefaultsKey)
                NotificationCenter.default.post(name: Self.didUpdateLanguageNotification, object: nil)
            }
            if context["routineSnapshotVersion"] != nil || context["routineActive"] != nil {
                UserDefaults.standard.set(context, forKey: Self.routineDefaultsKey)
                NotificationCenter.default.post(name: Self.didUpdateRoutineNotification, object: context)
            }
        }
    }

    func sendRoutineCommand(_ command: String) {
        guard WCSession.isSupported() else { return }
        try? WCSession.default.updateApplicationContext([
            "watchRoutineCommand": command,
            "watchRoutineCommandID": UUID().uuidString
        ])
    }
}
