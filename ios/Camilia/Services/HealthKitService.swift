import Foundation
import HealthKit

struct WorkoutSummary: Identifiable {
    let id: UUID
    let activityName: String
    let durationMinutes: Int
    let activeEnergy: Double?
    let startDate: Date
}

@MainActor
final class HealthKitService: ObservableObject {
    static let shared = HealthKitService()

    private let store = HKHealthStore()
    private var observerQueries: [HKObserverQuery] = []
    private var observersStarted = false

    @Published var isAuthorized = false
    @Published var sleepHours: Double?
    @Published var stepCount: Int?
    @Published var hrvAverage: Double?
    @Published var activeEnergy: Double?
    @Published var exerciseMinutesToday: Int?
    @Published var restingHeartRate: Double?
    @Published var heartRateAverage: Double?
    @Published var respiratoryRate: Double?
    @Published var oxygenSaturation: Double?
    @Published var mindfulMinutesToday: Int?
    @Published var recentWorkouts: [WorkoutSummary] = []
    @Published var glucoseReadings: [GlucoseReading] = []

    private init() {
        DeviceSourceService.shared.restoreLocal()
        refreshAuthorizationStatus()
    }

    var isAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    var todayWorkout: WorkoutSummary? {
        let calendar = Calendar.current
        return recentWorkouts.first { calendar.isDateInToday($0.startDate) }
    }

    var glucoseStabilityLabel: String? {
        guard !glucoseReadings.isEmpty else { return nil }
        let recent = glucoseReadings.prefix(12).map(\.valueMgDl)
        let avg = recent.reduce(0, +) / Double(recent.count)
        let variance = recent.map { pow($0 - avg, 2) }.reduce(0, +) / Double(recent.count)
        if variance < 400 { return "Glucosa estable" }
        if variance < 1200 { return "Glucosa variable" }
        return "Picos detectados"
    }

    private var readTypes: Set<HKObjectType> {
        var types: Set<HKObjectType> = [
            HKObjectType.categoryType(forIdentifier: .sleepAnalysis)!,
            HKObjectType.quantityType(forIdentifier: .stepCount)!,
            HKObjectType.quantityType(forIdentifier: .heartRateVariabilitySDNN)!,
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!,
            HKObjectType.quantityType(forIdentifier: .appleExerciseTime)!,
            HKObjectType.workoutType()
        ]
        let quantityIds: [HKQuantityTypeIdentifier] = [
            .bloodGlucose,
            .restingHeartRate,
            .heartRate,
            .respiratoryRate,
            .oxygenSaturation
        ]
        for id in quantityIds {
            if let type = HKQuantityType.quantityType(forIdentifier: id) {
                types.insert(type)
            }
        }
        if let mindful = HKObjectType.categoryType(forIdentifier: .mindfulSession) {
            types.insert(mindful)
        }
        return types
    }

    func refreshAuthorizationStatus() {
        guard isAvailable,
              let stepsType = HKObjectType.quantityType(forIdentifier: .stepCount) else {
            isAuthorized = false
            return
        }
        isAuthorized = store.authorizationStatus(for: stepsType) == .sharingAuthorized
    }

    func requestAuthorization() async {
        guard isAvailable else { return }

        do {
            try await store.requestAuthorization(toShare: [], read: readTypes)
            refreshAuthorizationStatus()
            guard isAuthorized else { return }
            await fetchTodayData()
            startBackgroundObserversIfNeeded()
        } catch {
            isAuthorized = false
        }
    }

    func fetchTodayData() async {
        #if targetEnvironment(simulator)
        return
        #endif
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await self.fetchSleep() }
            group.addTask { await self.fetchSteps() }
            group.addTask { await self.fetchHRV() }
            group.addTask { await self.fetchActiveEnergy() }
            group.addTask { await self.fetchExerciseMinutes() }
            group.addTask { await self.fetchRecentWorkouts() }
            group.addTask { await self.fetchGlucoseReadings() }
            group.addTask { await self.fetchRestingHeartRate() }
            group.addTask { await self.fetchHeartRateAverage() }
            group.addTask { await self.fetchRespiratoryRate() }
            group.addTask { await self.fetchOxygenSaturation() }
            group.addTask { await self.fetchMindfulMinutes() }
        }
        rebuildDetectedSources()
    }

    func performFullSync() async {
        #if targetEnvironment(simulator)
        return
        #endif
        guard isAuthorized else { return }
        await fetchTodayData()
        await syncToSupabase()
        await DeviceSourceService.shared.syncToSupabase()
        await GlucoseCorrelationService.shared.refresh()
    }

    func fetchGlucoseReadings() async {
        guard let glucoseType = HKQuantityType.quantityType(forIdentifier: .bloodGlucose) else {
            glucoseReadings = []
            return
        }

        let start = Date().addingTimeInterval(-7 * 86400)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date())
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)

        await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: glucoseType,
                predicate: predicate,
                limit: 200,
                sortDescriptors: [sort]
            ) { [weak self] _, samples, _ in
                let mgPerDL = HKUnit.gramUnit(with: .milli).unitDivided(by: HKUnit.literUnit(with: .deci))
                let mmolPerL = HKUnit.moleUnit(with: .milli, molarMass: HKUnitMolarMassBloodGlucose).unitDivided(by: .liter())
                let readings = (samples as? [HKQuantitySample] ?? []).map { sample -> GlucoseReading in
                    var mgDl = sample.quantity.doubleValue(for: mgPerDL)
                    if mgDl < 5 {
                        mgDl = sample.quantity.doubleValue(for: mmolPerL) * 18.0182
                    }
                    let revision = sample.sourceRevision
                    return GlucoseReading(
                        id: sample.uuid,
                        valueMgDl: mgDl,
                        recordedAt: sample.startDate,
                        source: revision.source.name,
                        bundleId: revision.source.bundleIdentifier
                    )
                }
                Task { @MainActor in
                    self?.glucoseReadings = readings.sorted { $0.recordedAt > $1.recordedAt }
                    for reading in readings.prefix(20) {
                        DeviceSourceService.shared.updateFromSamples(
                            bundleId: reading.bundleId ?? "",
                            sourceName: reading.source ?? "",
                            metric: "glucose",
                            date: reading.recordedAt
                        )
                    }
                    continuation.resume()
                }
            }
            store.execute(query)
        }
    }

    func syncToSupabase() async {
        guard isAuthorized else { return }
        await fetchTodayData()

        guard let userId = AuthService.shared.currentProfile?.id,
              let token = await AuthService.shared.accessToken else { return }

        let workoutPayload = recentWorkouts.prefix(5).map { workout in
            [
                "activity": workout.activityName,
                "duration_minutes": workout.durationMinutes,
                "active_energy": workout.activeEnergy as Any,
                "started_at": ISO8601DateFormatter().string(from: workout.startDate)
            ] as [String: Any]
        }

        let connectedSources = DeviceSourceService.shared.detectedSources.map { source in
            [
                "source_key": source.sourceKey,
                "display_name": source.displayName,
                "last_seen_at": ISO8601DateFormatter().string(from: source.lastSeenAt),
                "metrics": source.metricsAvailable
            ] as [String: Any]
        }

        let body: [String: Any] = [
            "user_id": userId.uuidString,
            "snapshot_date": String(ISO8601DateFormatter().string(from: Date()).prefix(10)),
            "sleep_hours": sleepHours as Any,
            "steps": stepCount as Any,
            "hrv_avg": hrvAverage as Any,
            "active_energy": activeEnergy as Any,
            "raw_data": [
                "recent_workouts": workoutPayload,
                "exercise_minutes": exerciseMinutesToday as Any,
                "resting_hr": restingHeartRate as Any,
                "heart_rate_avg": heartRateAverage as Any,
                "respiratory_rate": respiratoryRate as Any,
                "oxygen_saturation": oxygenSaturation as Any,
                "mindful_minutes": mindfulMinutesToday as Any,
                "glucose_readings_count": glucoseReadings.count,
                "connected_sources": connectedSources
            ] as [String: Any]
        ]

        var components = URLComponents(url: SupabaseConfig.url.appendingPathComponent("rest/v1/health_snapshots"), resolvingAgainstBaseURL: false)!
        components.queryItems = [URLQueryItem(name: "on_conflict", value: "user_id,snapshot_date")]
        var request = URLRequest(url: components.url!)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("resolution=merge-duplicates", forHTTPHeaderField: "Prefer")
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        _ = try? await URLSession.shared.data(for: request)
    }

    func startBackgroundObserversIfNeeded() {
        guard isAuthorized, !observersStarted else { return }
        observersStarted = true

        let sampleTypes: [HKSampleType] = [
            HKObjectType.categoryType(forIdentifier: .sleepAnalysis),
            HKQuantityType.quantityType(forIdentifier: .heartRateVariabilitySDNN),
            HKQuantityType.quantityType(forIdentifier: .bloodGlucose),
            HKObjectType.workoutType()
        ].compactMap { $0 }

        for sampleType in sampleTypes {
            let query = HKObserverQuery(sampleType: sampleType, predicate: nil) { _, completionHandler, _ in
                Task { @MainActor in
                    await HealthBackgroundSyncService.shared.handleHealthKitUpdate()
                }
                completionHandler()
            }
            store.execute(query)
            observerQueries.append(query)

            store.enableBackgroundDelivery(for: sampleType, frequency: .hourly) { _, _ in }
        }
    }

    private func rebuildDetectedSources() {
        var built: [DetectedHealthSource] = []
        let now = Date()

        func appendIfKnown(key: HealthDeviceKey, metric: String, date: Date?) {
            guard let date else { return }
            if let index = built.firstIndex(where: { $0.sourceKey == key.rawValue }) {
                if date > built[index].lastSeenAt { built[index].lastSeenAt = date }
                if !built[index].metricsAvailable.contains(metric) {
                    built[index].metricsAvailable.append(metric)
                }
            } else {
                built.append(DetectedHealthSource(
                    id: key.rawValue,
                    sourceKey: key.rawValue,
                    displayName: key.displayName,
                    bundleId: nil,
                    lastSeenAt: date,
                    metricsAvailable: [metric]
                ))
            }
        }

        if sleepHours != nil { appendIfKnown(key: .appleHealth, metric: "sleep", date: now) }
        if stepCount != nil { appendIfKnown(key: .appleHealth, metric: "steps", date: now) }
        if hrvAverage != nil { appendIfKnown(key: .appleHealth, metric: "hrv", date: now) }
        if let latestGlucose = glucoseReadings.first {
            if let key = HealthDeviceKey.match(bundleId: latestGlucose.bundleId ?? "", sourceName: latestGlucose.source ?? "") {
                appendIfKnown(key: key, metric: "glucose", date: latestGlucose.recordedAt)
            }
        }

        for source in DeviceSourceService.shared.detectedSources {
            if let index = built.firstIndex(where: { $0.sourceKey == source.sourceKey }) {
                if source.lastSeenAt > built[index].lastSeenAt { built[index].lastSeenAt = source.lastSeenAt }
                built[index].metricsAvailable = Array(Set(built[index].metricsAvailable + source.metricsAvailable)).sorted()
                if source.bundleId != nil { built[index].bundleId = source.bundleId }
            } else {
                built.append(source)
            }
        }

        DeviceSourceService.shared.upsertFromHealthKit(sources: built)
    }

    private func fetchSleep() async {
        guard let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else { return }

        let calendar = Calendar.current
        let start = calendar.startOfDay(for: Date().addingTimeInterval(-86400))
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date())

        await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: sleepType, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { [weak self] _, samples, _ in
                let asleep = (samples as? [HKCategorySample])?.filter {
                    $0.value == HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue ||
                    $0.value == HKCategoryValueSleepAnalysis.asleepCore.rawValue ||
                    $0.value == HKCategoryValueSleepAnalysis.asleepDeep.rawValue ||
                    $0.value == HKCategoryValueSleepAnalysis.asleepREM.rawValue
                } ?? []

                for sample in asleep {
                    let revision = sample.sourceRevision
                    Task { @MainActor in
                        DeviceSourceService.shared.updateFromSamples(
                            bundleId: revision.source.bundleIdentifier,
                            sourceName: revision.source.name,
                            metric: "sleep",
                            date: sample.endDate
                        )
                    }
                }

                let total = asleep.reduce(0.0) { $0 + $1.endDate.timeIntervalSince($1.startDate) }
                Task { @MainActor in
                    self?.sleepHours = total / 3600.0
                    continuation.resume()
                }
            }
            store.execute(query)
        }
    }

    private func fetchSteps() async {
        guard let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount) else { return }

        let calendar = Calendar.current
        let start = calendar.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date())

        await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: stepType, quantitySamplePredicate: predicate, options: .cumulativeSum) { [weak self] _, result, _ in
                let steps = result?.sumQuantity()?.doubleValue(for: .count()) ?? 0
                Task { @MainActor in
                    self?.stepCount = Int(steps)
                    continuation.resume()
                }
            }
            store.execute(query)
        }
    }

    private func fetchHRV() async {
        guard let hrvType = HKQuantityType.quantityType(forIdentifier: .heartRateVariabilitySDNN) else { return }

        let start = Date().addingTimeInterval(-7 * 86400)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date())

        await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: hrvType, quantitySamplePredicate: predicate, options: .discreteAverage) { [weak self] _, result, _ in
                let hrv = result?.averageQuantity()?.doubleValue(for: .secondUnit(with: .milli))
                Task { @MainActor in
                    self?.hrvAverage = hrv
                    continuation.resume()
                }
            }
            store.execute(query)
        }
    }

    private func fetchActiveEnergy() async {
        guard let energyType = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned) else { return }

        let calendar = Calendar.current
        let start = calendar.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date())

        await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: energyType, quantitySamplePredicate: predicate, options: .cumulativeSum) { [weak self] _, result, _ in
                let energy = result?.sumQuantity()?.doubleValue(for: .kilocalorie()) ?? 0
                Task { @MainActor in
                    self?.activeEnergy = energy
                    continuation.resume()
                }
            }
            store.execute(query)
        }
    }

    private func fetchExerciseMinutes() async {
        guard let exerciseType = HKQuantityType.quantityType(forIdentifier: .appleExerciseTime) else { return }

        let calendar = Calendar.current
        let start = calendar.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date())

        await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: exerciseType, quantitySamplePredicate: predicate, options: .cumulativeSum) { [weak self] _, result, _ in
                let minutes = result?.sumQuantity()?.doubleValue(for: .minute()) ?? 0
                Task { @MainActor in
                    self?.exerciseMinutesToday = Int(minutes)
                    continuation.resume()
                }
            }
            store.execute(query)
        }
    }

    private func fetchRestingHeartRate() async {
        guard let type = HKQuantityType.quantityType(forIdentifier: .restingHeartRate) else { return }
        let start = Date().addingTimeInterval(-2 * 86400)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date())

        await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: type, quantitySamplePredicate: predicate, options: .discreteAverage) { [weak self] _, result, _ in
                let value = result?.averageQuantity()?.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
                Task { @MainActor in
                    self?.restingHeartRate = value
                    continuation.resume()
                }
            }
            store.execute(query)
        }
    }

    private func fetchHeartRateAverage() async {
        guard let type = HKQuantityType.quantityType(forIdentifier: .heartRate) else { return }
        let calendar = Calendar.current
        let start = calendar.date(byAdding: .hour, value: -12, to: Date()) ?? Date()
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date())

        await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: type, quantitySamplePredicate: predicate, options: .discreteAverage) { [weak self] _, result, _ in
                let value = result?.averageQuantity()?.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
                Task { @MainActor in
                    self?.heartRateAverage = value
                    continuation.resume()
                }
            }
            store.execute(query)
        }
    }

    private func fetchRespiratoryRate() async {
        guard let type = HKQuantityType.quantityType(forIdentifier: .respiratoryRate) else { return }
        let start = Date().addingTimeInterval(-86400)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date())

        await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: type, quantitySamplePredicate: predicate, options: .discreteAverage) { [weak self] _, result, _ in
                let value = result?.averageQuantity()?.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
                Task { @MainActor in
                    self?.respiratoryRate = value
                    continuation.resume()
                }
            }
            store.execute(query)
        }
    }

    private func fetchOxygenSaturation() async {
        guard let type = HKQuantityType.quantityType(forIdentifier: .oxygenSaturation) else { return }
        let start = Date().addingTimeInterval(-86400)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date())

        await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: type, quantitySamplePredicate: predicate, options: .discreteAverage) { [weak self] _, result, _ in
                let value = result?.averageQuantity()?.doubleValue(for: .percent())
                Task { @MainActor in
                    self?.oxygenSaturation = value.map { $0 * 100 }
                    continuation.resume()
                }
            }
            store.execute(query)
        }
    }

    private func fetchMindfulMinutes() async {
        guard let mindfulType = HKObjectType.categoryType(forIdentifier: .mindfulSession) else { return }
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date())

        await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: mindfulType, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { [weak self] _, samples, _ in
                let total = (samples as? [HKCategorySample] ?? []).reduce(0.0) {
                    $0 + $1.endDate.timeIntervalSince($1.startDate)
                }
                Task { @MainActor in
                    self?.mindfulMinutesToday = Int(total / 60)
                    continuation.resume()
                }
            }
            store.execute(query)
        }
    }

    private func fetchRecentWorkouts() async {
        let workoutType = HKObjectType.workoutType()
        let start = Date().addingTimeInterval(-7 * 86400)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date())
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)

        await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: workoutType, predicate: predicate, limit: 10, sortDescriptors: [sort]) { [weak self] _, samples, _ in
                let workouts = (samples as? [HKWorkout] ?? []).map { workout in
                    let energy = workout.totalEnergyBurned?.doubleValue(for: .kilocalorie())
                    let revision = workout.sourceRevision
                    Task { @MainActor in
                        DeviceSourceService.shared.updateFromSamples(
                            bundleId: revision.source.bundleIdentifier,
                            sourceName: revision.source.name,
                            metric: "workout",
                            date: workout.endDate
                        )
                    }
                    return WorkoutSummary(
                        id: workout.uuid,
                        activityName: Self.workoutName(for: workout.workoutActivityType),
                        durationMinutes: Int(workout.duration / 60),
                        activeEnergy: energy,
                        startDate: workout.startDate
                    )
                }
                Task { @MainActor in
                    self?.recentWorkouts = workouts
                    continuation.resume()
                }
            }
            store.execute(query)
        }
    }

    nonisolated private static func workoutName(for type: HKWorkoutActivityType) -> String {
        switch type {
        case .traditionalStrengthTraining: return "Fuerza"
        case .functionalStrengthTraining: return "Funcional"
        case .running: return "Correr"
        case .walking: return "Caminar"
        case .cycling: return "Ciclismo"
        case .highIntensityIntervalTraining: return "HIIT"
        case .yoga: return "Yoga"
        case .swimming: return "Natación"
        case .crossTraining: return "Cross training"
        default: return "Entrenamiento"
        }
    }
}
