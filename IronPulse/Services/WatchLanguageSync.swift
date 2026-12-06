import Foundation
import WatchConnectivity

/// Mantiene el idioma elegido en el iPhone disponible para el companion de Watch.
final class WatchLanguageSync: NSObject, WCSessionDelegate {
    static let shared = WatchLanguageSync()
    static let didReceiveRoutineCommand = Notification.Name("WatchLanguageSync.didReceiveRoutineCommand")

    private override init() {}

    func activate(language: String) {
        guard WCSession.isSupported() else { return }

        let session = WCSession.default
        session.delegate = self
        session.activate()
        send(language: language)
    }

    func send(language: String) {
        guard WCSession.isSupported() else { return }
        try? WCSession.default.updateApplicationContext(["appLanguage": language])
    }

    /// Publishes the guided-workout state to the companion Watch app. The
    /// payload only contains display data; the phone remains the source of
    /// truth for the SwiftData workout log.
    func sendRoutineSnapshot(_ snapshot: [String: Any]) {
        guard WCSession.isSupported() else { return }
        var context = snapshot
        context["appLanguage"] = AppLanguage.current.rawValue
        context["routineSnapshotVersion"] = Date().timeIntervalSince1970
        try? WCSession.default.updateApplicationContext(context)
    }

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        guard activationState == .activated else { return }
        send(language: AppLanguage.current.rawValue)
    }

    func sessionDidBecomeInactive(_ session: WCSession) {}

    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        guard let command = applicationContext["watchRoutineCommand"] as? String else { return }
        DispatchQueue.main.async {
            NotificationCenter.default.post(name: Self.didReceiveRoutineCommand, object: command)
        }
    }
}
