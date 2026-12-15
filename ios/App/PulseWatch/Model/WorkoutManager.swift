import Foundation
import HealthKit

/// The workout recorded in Health: an HKWorkoutSession with a live builder, started with the timer.
/// It also keeps the app running when the wrist is down, so the cues keep coming.
final class WorkoutManager: NSObject, ObservableObject {
    @Published private(set) var heartRate: Double = 0
    @Published private(set) var calories: Double = 0

    private let store = HKHealthStore()
    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?

    var available: Bool { HKHealthStore.isHealthDataAvailable() }

    func requestAuthorization() async {
        guard available else { return }
        let share: Set<HKSampleType> = [HKQuantityType.workoutType(), HKQuantityType(.activeEnergyBurned)]
        let read: Set<HKObjectType> = [HKQuantityType(.heartRate), HKQuantityType(.activeEnergyBurned), HKQuantityType.workoutType()]
        try? await store.requestAuthorization(toShare: share, read: read)
    }

    func start(_ mode: Mode) {
        guard available else { return }
        heartRate = 0; calories = 0
        let config = HKWorkoutConfiguration()
        config.activityType = mode == .custom ? .functionalStrengthTraining : .highIntensityIntervalTraining
        config.locationType = .indoor
        do {
            let s = try HKWorkoutSession(healthStore: store, configuration: config)
            let b = s.associatedWorkoutBuilder()
            b.dataSource = HKLiveWorkoutDataSource(healthStore: store, workoutConfiguration: config)
            s.delegate = self
            b.delegate = self
            session = s; builder = b
            let now = Date()
            s.startActivity(with: now)
            b.beginCollection(withStart: now) { _, _ in }
        } catch {
            session = nil; builder = nil
        }
    }

    func pause() { session?.pause() }
    func resume() { session?.resume() }

    /// End the session: saved to Health, or thrown away (a workout stopped in its first minute)
    func end(save: Bool) {
        guard let s = session, let b = builder else { return }
        session = nil; builder = nil
        s.end()
        b.endCollection(withEnd: Date()) { _, _ in
            if save { b.finishWorkout { _, _ in } } else { b.discardWorkout() }
        }
    }
}

extension WorkoutManager: HKWorkoutSessionDelegate {
    func workoutSession(_ workoutSession: HKWorkoutSession, didChangeTo toState: HKWorkoutSessionState,
                        from fromState: HKWorkoutSessionState, date: Date) {}
    func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {}
}

extension WorkoutManager: HKLiveWorkoutBuilderDelegate {
    func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}

    func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder, didCollectDataOf collectedTypes: Set<HKSampleType>) {
        var hr: Double?, kcal: Double?
        if let st = workoutBuilder.statistics(for: HKQuantityType(.heartRate)), let q = st.mostRecentQuantity() {
            hr = q.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
        }
        if let st = workoutBuilder.statistics(for: HKQuantityType(.activeEnergyBurned)), let q = st.sumQuantity() {
            kcal = q.doubleValue(for: .kilocalorie())
        }
        DispatchQueue.main.async {
            if let hr = hr { self.heartRate = hr }
            if let kcal = kcal { self.calories = kcal }
        }
    }
}
