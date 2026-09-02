import Foundation
import UserNotifications

final class NotificationManager: NSObject, ObservableObject {
    static let shared = NotificationManager()

    @Published private(set) var isAuthorized = false

    override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
        checkAuthorization()
    }

    func requestAuthorization() {
        Task {
            _ = try? await requestAuthorizationIfNeeded()
        }
    }

    func sendTestNotification() async throws {
        guard try await requestAuthorizationIfNeeded() else {
            throw NotificationSetupError.permissionDenied
        }

        let content = UNMutableNotificationContent()
        content.title = "iPhone Bridge Test"
        content.body = "If this appears on your watch, notification sharing is working."
        content.sound = .default
        content.categoryIdentifier = "BRIDGE_TEST"

        let request = UNNotificationRequest(
            identifier: "bridge-test-\(UUID().uuidString)",
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)
        )
        try await UNUserNotificationCenter.current().add(request)
    }

    @discardableResult
    private func requestAuthorizationIfNeeded() async throws -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        let granted: Bool

        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            granted = true
        case .notDetermined:
            granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
        case .denied:
            granted = false
        @unknown default:
            granted = false
        }

        await MainActor.run {
            self.isAuthorized = granted
        }
        return granted
    }

    private func checkAuthorization() {
        Task {
            let settings = await UNUserNotificationCenter.current().notificationSettings()
            let authorized = settings.authorizationStatus == .authorized ||
                settings.authorizationStatus == .provisional ||
                settings.authorizationStatus == .ephemeral
            await MainActor.run {
                self.isAuthorized = authorized
            }
        }
    }
}

extension NotificationManager: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }
}

enum NotificationSetupError: LocalizedError {
    case permissionDenied

    var errorDescription: String? {
        "Allow notifications for iPhone Bridge in Settings to send a test alert."
    }
}
