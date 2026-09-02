import Foundation
import UserNotifications

class NotificationFilterService {
    static let shared = NotificationFilterService()

    // MARK: - Filter Settings (Persisted in UserDefaults)

    private let defaults = UserDefaults.standard

    private let allowedAppsKey = "notificationFilterAllowedApps"
    private let blockedAppsKey = "notificationFilterBlockedApps"
    private let filterModeKey = "notificationFilterMode" // "allowAll", "allowList", "blockList"
    private let muteDuringDNDKey = "notificationMuteDuringDND"

    enum FilterMode: String {
        case allowAll = "allowAll"
        case allowList = "allowList"
        case blockList = "blockList"
    }

    private init() {}

    // MARK: - Filter Settings Access

    var filterMode: FilterMode {
        get {
            let mode = defaults.string(forKey: filterModeKey) ?? FilterMode.allowAll.rawValue
            return FilterMode(rawValue: mode) ?? .allowAll
        }
        set {
            defaults.set(newValue.rawValue, forKey: filterModeKey)
        }
    }

    var muteDuringDND: Bool {
        get { defaults.bool(forKey: muteDuringDNDKey) }
        set { defaults.set(newValue, forKey: muteDuringDNDKey) }
    }

    var allowedApps: Set<String> {
        get {
            let array = defaults.stringArray(forKey: allowedAppsKey) ?? []
            return Set(array)
        }
        set {
            defaults.set(Array(newValue), forKey: allowedAppsKey)
        }
    }

    var blockedApps: Set<String> {
        get {
            let array = defaults.stringArray(forKey: blockedAppsKey) ?? []
            return Set(array)
        }
        set {
            defaults.set(Array(newValue), forKey: blockedAppsKey)
        }
    }

    // MARK: - Filtering Logic

    func shouldForward(notification: UNNotification) -> Bool {
        let request = notification.request

        // Extract app bundle ID from the notification
        // For local notifications, this might be our own bundle ID
        // For remote notifications, we can extract from category or other metadata
        let bundleId = extractBundleId(from: request)

        // Check if we're in Do Not Disturb mode
        if muteDuringDND && isDoNotDisturbActive() {
            print("🔕 Notification muted - Do Not Disturb is active")
            return false
        }

        // Apply filter mode
        switch filterMode {
        case .allowAll:
            return true

        case .allowList:
            let shouldAllow = allowedApps.contains(bundleId)
            if !shouldAllow {
                print("🚫 Notification blocked - not in allow list: \(bundleId)")
            }
            return shouldAllow

        case .blockList:
            let shouldBlock = blockedApps.contains(bundleId)
            if shouldBlock {
                print("🚫 Notification blocked - in block list: \(bundleId)")
            }
            return !shouldBlock
        }
    }

    // MARK: - Notification Categorization

    enum NotificationCategory: String {
        case messaging = "messaging"
        case social = "social"
        case email = "email"
        case productivity = "productivity"
        case entertainment = "entertainment"
        case system = "system"
        case other = "other"
    }

    func categorize(notification: UNNotification) -> NotificationCategory {
        let bundleId = extractBundleId(from: notification.request)
        let categoryId = notification.request.content.categoryIdentifier

        // Categorize based on bundle ID patterns
        if bundleId.contains("messages") || bundleId.contains("telegram") ||
           bundleId.contains("whatsapp") || bundleId.contains("signal") ||
           categoryId.lowercased().contains("message") {
            return .messaging
        }

        if bundleId.contains("instagram") || bundleId.contains("facebook") ||
           bundleId.contains("twitter") || bundleId.contains("linkedin") ||
           categoryId.lowercased().contains("social") {
            return .social
        }

        if bundleId.contains("mail") || bundleId.contains("gmail") ||
           bundleId.contains("outlook") || categoryId.lowercased().contains("email") {
            return .email
        }

        if bundleId.contains("calendar") || bundleId.contains("reminders") ||
           bundleId.contains("notes") || bundleId.contains("slack") {
            return .productivity
        }

        if bundleId.contains("youtube") || bundleId.contains("spotify") ||
           bundleId.contains("netflix") || bundleId.contains("music") {
            return .entertainment
        }

        if bundleId.contains("apple") && bundleId.contains("system") {
            return .system
        }

        return .other
    }

    // MARK: - Helper Methods

    private func extractBundleId(from request: UNNotificationRequest) -> String {
        // Try to extract from user info
        if let bundleId = request.content.userInfo["bundleIdentifier"] as? String {
            return bundleId
        }

        // Try to extract from category (some apps include it)
        let category = request.content.categoryIdentifier
        if !category.isEmpty {
            return category
        }

        // Fallback to our own bundle ID (for local notifications)
        return Bundle.main.bundleIdentifier ?? "unknown"
    }

    private func isDoNotDisturbActive() -> Bool {
        // Note: iOS doesn't provide a public API to check DND status
        // We can check notification settings, but it's not 100% reliable
        // For now, we'll return false and let the user control this via settings
        return false
    }

    // MARK: - App Management

    func addToAllowList(_ bundleId: String) {
        var apps = allowedApps
        apps.insert(bundleId)
        allowedApps = apps
    }

    func removeFromAllowList(_ bundleId: String) {
        var apps = allowedApps
        apps.remove(bundleId)
        allowedApps = apps
    }

    func addToBlockList(_ bundleId: String) {
        var apps = blockedApps
        apps.insert(bundleId)
        blockedApps = apps
    }

    func removeFromBlockList(_ bundleId: String) {
        var apps = blockedApps
        apps.remove(bundleId)
        blockedApps = apps
    }

    // MARK: - Extract Notification Data

    struct NotificationData {
        let appBundleId: String
        let appName: String
        let title: String
        let message: String
        let category: NotificationCategory
        let timestamp: Date
        let hasActions: Bool
        let actions: [String]
    }

    func extractData(from notification: UNNotification) -> NotificationData {
        let content = notification.request.content
        let bundleId = extractBundleId(from: notification.request)

        // Try to get app name from bundle ID
        let appName = getAppName(from: bundleId) ?? "Unknown App"

        // Extract title and message
        let title = content.title
        let message = content.body

        // Get category
        let category = categorize(notification: notification)

        // Get timestamp
        let timestamp = notification.date

        // Check for actions (simplified - would need async context for full implementation)
        let actions: [String] = []

        return NotificationData(
            appBundleId: bundleId,
            appName: appName,
            title: title,
            message: message,
            category: category,
            timestamp: timestamp,
            hasActions: !actions.isEmpty,
            actions: actions
        )
    }

    private func getAppName(from bundleId: String) -> String? {
        // Try to get app name from bundle ID
        // This is a simplified version - in a real app, you'd maintain a mapping
        let components = bundleId.components(separatedBy: ".")
        return components.last?.capitalized
    }
}
