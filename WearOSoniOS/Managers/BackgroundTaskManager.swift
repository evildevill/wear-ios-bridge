import BackgroundTasks
import Foundation

final class BackgroundTaskManager: ObservableObject {
    static let shared = BackgroundTaskManager()

    static let connectionMaintenanceTaskIdentifier = "com.wearosios.connectionmaintenance"
    static let contactSyncTaskIdentifier = "com.wearosios.contactsync"

    private let connectionMaintenanceInterval: TimeInterval = 30 * 60
    private let contactSyncInterval: TimeInterval = 60 * 60

    private init() {}

    func registerBackgroundTasks() {
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: Self.connectionMaintenanceTaskIdentifier,
            using: nil
        ) { task in
            self.handleConnectionMaintenanceTask(task: task as! BGAppRefreshTask)
        }

        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: Self.contactSyncTaskIdentifier,
            using: nil
        ) { task in
            self.handleContactSyncTask(task: task as! BGProcessingTask)
        }
    }

    func scheduleAllBackgroundTasks() {
        scheduleConnectionMaintenanceTask()
        scheduleContactSyncTask()
    }

    private func scheduleConnectionMaintenanceTask() {
        BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: Self.connectionMaintenanceTaskIdentifier)
        let request = BGAppRefreshTaskRequest(identifier: Self.connectionMaintenanceTaskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: connectionMaintenanceInterval)

        do {
            try BGTaskScheduler.shared.submit(request)
            AppLogger.logBackgroundTask(taskId: request.identifier, status: "scheduled")
        } catch {
            AppLogger.error("Failed to schedule connection refresh", category: .background, error: error)
        }
    }

    private func scheduleContactSyncTask() {
        BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: Self.contactSyncTaskIdentifier)
        let request = BGProcessingTaskRequest(identifier: Self.contactSyncTaskIdentifier)
        request.requiresNetworkConnectivity = false
        request.requiresExternalPower = false
        request.earliestBeginDate = Date(timeIntervalSinceNow: contactSyncInterval)

        do {
            try BGTaskScheduler.shared.submit(request)
            AppLogger.logBackgroundTask(taskId: request.identifier, status: "scheduled")
        } catch {
            AppLogger.error("Failed to schedule contact sync", category: .background, error: error)
        }
    }

    private func handleConnectionMaintenanceTask(task: BGAppRefreshTask) {
        scheduleConnectionMaintenanceTask()
        let completion = BackgroundTaskCompletion(task: task)
        let operation = Task { @MainActor in
            guard !Task.isCancelled else { return }
            BluetoothManager.shared.startAdvertising()

            if BluetoothManager.shared.isSecureSessionReady {
                do {
                    try BluetoothManager.shared.sendDataToConnectedWatch([
                        "type": "ping",
                        "timestamp": Int64(Date().timeIntervalSince1970 * 1_000)
                    ])
                    completion.finish(success: true)
                } catch {
                    completion.finish(success: false)
                }
            } else {
                completion.finish(success: true)
            }
        }
        task.expirationHandler = {
            operation.cancel()
            completion.finish(success: false)
        }
    }

    private func handleContactSyncTask(task: BGProcessingTask) {
        scheduleContactSyncTask()
        let completion = BackgroundTaskCompletion(task: task)
        let operation = Task { @MainActor in
            guard !Task.isCancelled else { return }
            guard BluetoothManager.shared.hasActiveConnection,
                  ContactsManager.shared.contactPermissionGranted else {
                completion.finish(success: true)
                return
            }

            do {
                try await ContactsManager.shared.performIncrementalSync()
                completion.finish(success: true)
            } catch {
                AppLogger.error("Background contact sync failed", category: .background, error: error)
                completion.finish(success: false)
            }
        }
        task.expirationHandler = {
            operation.cancel()
            completion.finish(success: false)
        }
    }

    func handleAppDidEnterBackground() {
        scheduleAllBackgroundTasks()
        BluetoothManager.shared.handleAppEnteredBackground()
    }

    func handleAppWillEnterForeground() {
        BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: Self.connectionMaintenanceTaskIdentifier)
        BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: Self.contactSyncTaskIdentifier)
        BluetoothManager.shared.handleAppEnteredForeground()
    }

    func handleAppWillTerminate() {
        BluetoothManager.shared.handleAppEnteredBackground()
    }
}

private final class BackgroundTaskCompletion: @unchecked Sendable {
    private let lock = NSLock()
    private let task: BGTask
    private var isFinished = false

    init(task: BGTask) {
        self.task = task
    }

    func finish(success: Bool) {
        lock.lock()
        guard !isFinished else {
            lock.unlock()
            return
        }
        isFinished = true
        lock.unlock()
        task.setTaskCompleted(success: success)
    }
}
