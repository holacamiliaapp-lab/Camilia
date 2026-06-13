import BackgroundTasks
import Foundation

@MainActor
final class HealthBackgroundSyncService {
    static let shared = HealthBackgroundSyncService()

    static let taskIdentifier = "com.camilia.app.health-sync"

    private var lastSyncAt: Date?
    private let minSyncInterval: TimeInterval = 300

    private init() {}

    func registerBackgroundTasks() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: Self.taskIdentifier, using: nil) { task in
            guard let refreshTask = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            Task { @MainActor in
                await self.handleBackgroundRefresh(task: refreshTask)
            }
        }
    }

    func scheduleBackgroundRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: Self.taskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 3600)
        try? BGTaskScheduler.shared.submit(request)
    }

    func syncOnForegroundIfNeeded() async {
        if let lastSyncAt, Date().timeIntervalSince(lastSyncAt) < minSyncInterval { return }
        await performSync()
    }

    func handleHealthKitUpdate() async {
        if let lastSyncAt, Date().timeIntervalSince(lastSyncAt) < minSyncInterval { return }
        await performSync()
    }

    private func handleBackgroundRefresh(task: BGAppRefreshTask) async {
        scheduleBackgroundRefresh()
        task.expirationHandler = {}

        if AuthService.shared.isAuthenticated {
            await performSync()
        }
        task.setTaskCompleted(success: true)
    }

    private func performSync() async {
        lastSyncAt = Date()
        HealthKitService.shared.refreshAuthorizationStatus()
        guard HealthKitService.shared.isAuthorized else { return }
        await HealthKitService.shared.performFullSync()
        WatchSyncService.shared.pushStateToWatch()
    }
}
