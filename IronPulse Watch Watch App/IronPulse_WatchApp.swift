//
//  IronPulse_WatchApp.swift
//  IronPulse Watch Watch App
//
//  Created by Diego on 2026-09-27.
//

import SwiftUI
import WatchKit
import HealthKit

final class WatchExtensionDelegate: NSObject, WKExtensionDelegate {
    func handle(_ workoutConfiguration: HKWorkoutConfiguration) {
        Task { @MainActor in
            await WatchWorkoutManager.shared.start(configuration: workoutConfiguration)
        }
    }
}

@main
struct IronPulse_Watch_Watch_AppApp: App {
    @WKExtensionDelegateAdaptor(WatchExtensionDelegate.self) private var extensionDelegate
    init() {
        WatchLanguageSync.shared.activate()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
