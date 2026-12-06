import Foundation
import HealthKit
import Combine

@MainActor
final class WatchWorkoutManager: NSObject, ObservableObject {
    static let shared = WatchWorkoutManager()
    enum State: Equatable {
        case idle
        case preparing
        case running
        case paused
        case ended
        case failed
    }

    @Published private(set) var state: State = .idle
    @Published private(set) var activeEnergyKilocalories = 0.0
    @Published private(set) var heartRateBPM: Double?
    @Published private(set) var elapsedSeconds = 0.0
    @Published private(set) var errorMessage: String?
    @Published private(set) var routineActive = false
    @Published private(set) var exerciseName = ""
    @Published private(set) var setNumber = 0
    @Published private(set) var setTotal = 0
    @Published private(set) var target = ""
    @Published private(set) var routinePhase = "ready"
    @Published private(set) var restRemainingSeconds = 0

    private let healthStore = HKHealthStore()
    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?
    private var startedAt: Date?
    private var pausedAt: Date?
    private var pausedDuration = 0.0
    private var timer: Timer?

    override init() {
        super.init()
        if let snapshot = UserDefaults.standard.dictionary(forKey: WatchLanguageSync.routineDefaultsKey) {
            applyRoutineSnapshot(snapshot)
        }
    }

    var elapsedText: String {
        let seconds = max(0, Int(elapsedSeconds.rounded(.down)))
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    var energyText: String { String(Int(activeEnergyKilocalories.rounded())) }
    var heartRateText: String { heartRateBPM.map { String(Int($0.rounded())) } ?? "—" }
    var restText: String { String(format: "%02d:%02d", restRemainingSeconds / 60, restRemainingSeconds % 60) }

    func start() async {
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .traditionalStrengthTraining
        configuration.locationType = .indoor
        await start(configuration: configuration)
    }

    func start(configuration: HKWorkoutConfiguration) async {
        guard state == .idle || state == .ended || state == .failed else { return }
        guard HKHealthStore.isHealthDataAvailable() else {
            presentError(WatchCopy.text(
                "Salud no está disponible en este reloj.",
                "Health is unavailable on this watch.",
                "Santé n’est pas disponible sur cette montre."
            ))
            return
        }

        state = .preparing
        do {
            let workoutType = HKObjectType.workoutType()
            var readTypes = Set<HKObjectType>()
            if let activeEnergy = HKObjectType.quantityType(forIdentifier: .activeEnergyBurned) {
                readTypes.insert(activeEnergy)
            }
            if let heartRate = HKObjectType.quantityType(forIdentifier: .heartRate) {
                readTypes.insert(heartRate)
            }
            try await healthStore.requestAuthorization(toShare: [workoutType], read: readTypes)

            let session = try HKWorkoutSession(healthStore: healthStore, configuration: configuration)
            let builder = session.associatedWorkoutBuilder()
            builder.dataSource = HKLiveWorkoutDataSource(healthStore: healthStore, workoutConfiguration: configuration)
            session.delegate = self
            builder.delegate = self

            self.session = session
            self.builder = builder
            self.startedAt = Date()
            self.pausedAt = nil
            self.pausedDuration = 0
            self.activeEnergyKilocalories = 0
            self.heartRateBPM = nil
            self.elapsedSeconds = 0

            try await builder.beginCollection(at: Date())
            session.startActivity(with: Date())
            state = .running
            startTimer()
        } catch {
            cleanUp()
            presentError(error.localizedDescription)
        }
    }

    func togglePause() {
        guard let session else { return }
        switch state {
        case .running:
            pausedAt = Date()
            session.pause()
            state = .paused
            timer?.invalidate()
        case .paused:
            if let pausedAt {
                pausedDuration += Date().timeIntervalSince(pausedAt)
            }
            self.pausedAt = nil
            session.resume()
            state = .running
            startTimer()
        default:
            return
        }
    }

    func finish() async {
        guard let session, let builder else { return }
        timer?.invalidate()
        timer = nil
        session.end()

        do {
            try await builder.endCollection(at: Date())
            _ = try await builder.finishWorkout()
            state = .ended
            cleanUp(keepingSummary: true)
        } catch {
            cleanUp()
            presentError(error.localizedDescription)
        }
    }

    func clearError() {
        errorMessage = nil
        if state == .failed { state = .idle }
    }

    private func startTimer() {
        timer?.invalidate()
        updateElapsedTime()
        timer = Timer.scheduledTimer(
            timeInterval: 1,
            target: self,
            selector: #selector(timerDidTick),
            userInfo: nil,
            repeats: true
        )
    }

    @objc private func timerDidTick() {
        updateElapsedTime()
        updateRestTime()
    }

    private func updateElapsedTime() {
        guard let startedAt else { return }
        elapsedSeconds = max(0, Date().timeIntervalSince(startedAt) - pausedDuration)
    }

    private func updateRestTime() {
        guard routinePhase == "rest", let snapshot = UserDefaults.standard.dictionary(forKey: WatchLanguageSync.routineDefaultsKey), let end = snapshot["routineRestEndsAt"] as? Double else {
            restRemainingSeconds = 0
            return
        }
        restRemainingSeconds = max(0, Int(Date(timeIntervalSince1970: end).timeIntervalSinceNow.rounded(.up)))
    }

    func applyRoutineSnapshot(_ snapshot: [String: Any]) {
        routineActive = snapshot["routineActive"] as? Bool ?? false
        exerciseName = snapshot["routineExerciseName"] as? String ?? ""
        setNumber = snapshot["routineSetNumber"] as? Int ?? 0
        setTotal = snapshot["routineSetTotal"] as? Int ?? 0
        target = snapshot["routineTarget"] as? String ?? ""
        routinePhase = snapshot["routinePhase"] as? String ?? "ready"
        updateRestTime()
        if routinePhase == "rest", timer == nil { startTimer() }
    }

    func sendRoutineCommand(_ command: String) {
        WatchLanguageSync.shared.sendRoutineCommand(command)
    }

    private func cleanUp(keepingSummary: Bool = false) {
        timer?.invalidate()
        timer = nil
        session = nil
        builder = nil
        startedAt = nil
        pausedAt = nil
        pausedDuration = 0
        if !keepingSummary {
            activeEnergyKilocalories = 0
            heartRateBPM = nil
            elapsedSeconds = 0
        }
    }

    private func presentError(_ message: String) {
        errorMessage = message
        state = .failed
    }
}

extension WatchWorkoutManager: HKWorkoutSessionDelegate {
    nonisolated func workoutSession(
        _ workoutSession: HKWorkoutSession,
        didChangeTo toState: HKWorkoutSessionState,
        from fromState: HKWorkoutSessionState,
        date: Date
    ) {
        Task { @MainActor [weak self] in
            guard let self, self.session === workoutSession else { return }
            switch toState {
            case .running:
                if self.state != .paused { self.state = .running }
            case .paused:
                self.state = .paused
            case .ended:
                self.timer?.invalidate()
            default:
                break
            }
        }
    }

    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {
        Task { @MainActor [weak self] in
            self?.cleanUp()
            self?.presentError(error.localizedDescription)
        }
    }
}

extension WatchWorkoutManager: HKLiveWorkoutBuilderDelegate {
    nonisolated func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}

    nonisolated func workoutBuilder(
        _ workoutBuilder: HKLiveWorkoutBuilder,
        didCollectDataOf collectedTypes: Set<HKSampleType>
    ) {
        let activeEnergyType = HKQuantityType(.activeEnergyBurned)
        let heartRateType = HKQuantityType(.heartRate)
        let energy = workoutBuilder.statistics(for: activeEnergyType)?
            .sumQuantity()?
            .doubleValue(for: .kilocalorie())
        let heartRate = workoutBuilder.statistics(for: heartRateType)?
            .mostRecentQuantity()?
            .doubleValue(for: HKUnit.count().unitDivided(by: .minute()))

        Task { @MainActor [weak self] in
            guard let self else { return }
            if collectedTypes.contains(activeEnergyType), let energy {
                self.activeEnergyKilocalories = energy
            }
            if collectedTypes.contains(heartRateType), let heartRate {
                self.heartRateBPM = heartRate
            }
        }
    }
}
