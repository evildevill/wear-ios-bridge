import Foundation
import OSLog

/// Centralized logging utility for iPhone Bridge
/// Uses OSLog for native iOS logging with categories and subsystems
class AppLogger {

    // MARK: - Subsystems

    private static let subsystem = Bundle.main.bundleIdentifier ?? "com.wearosios"

    // MARK: - Log Categories

    enum Category: String {
        case bluetooth = "Bluetooth"
        case ancs = "ANCS"
        case health = "Health"
        case contacts = "Contacts"
        case calls = "Calls"
        case media = "Media"
        case appIcon = "AppIcon"
        case data = "Data"
        case background = "Background"
        case encryption = "Encryption"
        case ui = "UI"
        case general = "General"
    }

    // MARK: - Loggers by Category

    private static var loggers: [Category: Logger] = [:]

    private static func logger(for category: Category) -> Logger {
        if let existing = loggers[category] {
            return existing
        }
        let newLogger = Logger(subsystem: subsystem, category: category.rawValue)
        loggers[category] = newLogger
        return newLogger
    }

    // MARK: - Logging Methods

    /// Debug-level logging (verbose, for development)
    static func debug(_ message: String, category: Category = .general, file: String = #file, function: String = #function, line: Int = #line) {
        let fileName = (file as NSString).lastPathComponent
        let emoji = emojiForCategory(category)
        logger(for: category).debug("🔍 \(emoji) [\(fileName):\(line)] \(function) - \(message)")
    }

    /// Info-level logging (standard operation)
    static func info(_ message: String, category: Category = .general, file: String = #file, function: String = #function, line: Int = #line) {
        let fileName = (file as NSString).lastPathComponent
        let emoji = emojiForCategory(category)
        logger(for: category).info("ℹ️ \(emoji) [\(fileName):\(line)] \(function) - \(message)")
    }

    /// Warning-level logging (potential issues)
    static func warning(_ message: String, category: Category = .general, file: String = #file, function: String = #function, line: Int = #line) {
        let fileName = (file as NSString).lastPathComponent
        let emoji = emojiForCategory(category)
        logger(for: category).warning("⚠️ \(emoji) [\(fileName):\(line)] \(function) - \(message)")
    }

    /// Error-level logging (failures)
    static func error(_ message: String, category: Category = .general, error: Error? = nil, file: String = #file, function: String = #function, line: Int = #line) {
        let fileName = (file as NSString).lastPathComponent
        let emoji = emojiForCategory(category)
        var fullMessage = "❌ \(emoji) [\(fileName):\(line)] \(function) - \(message)"
        if let error = error {
            fullMessage += " | Error: \(error.localizedDescription)"
        }
        logger(for: category).error("\(fullMessage)")
    }

    /// Success-level logging (important successful operations)
    static func success(_ message: String, category: Category = .general, file: String = #file, function: String = #function, line: Int = #line) {
        let fileName = (file as NSString).lastPathComponent
        let emoji = emojiForCategory(category)
        logger(for: category).info("✅ \(emoji) [\(fileName):\(line)] \(function) - \(message)")
    }

    // MARK: - Event Logging

    /// Log a significant event (e.g., state changes)
    static func event(_ message: String, category: Category = .general, file: String = #file, function: String = #function, line: Int = #line) {
        let fileName = (file as NSString).lastPathComponent
        let emoji = emojiForCategory(category)
        logger(for: category).notice("🔔 \(emoji) [\(fileName):\(line)] \(function) - \(message)")
    }

    // MARK: - Helper Methods

    private static func emojiForCategory(_ category: Category) -> String {
        switch category {
        case .bluetooth: return "📡"
        case .ancs: return "🔔"
        case .health: return "❤️"
        case .contacts: return "👥"
        case .calls: return "📞"
        case .media: return "🎵"
        case .appIcon: return "🖼️"
        case .data: return "💾"
        case .background: return "⏰"
        case .encryption: return "🔐"
        case .ui: return "🎨"
        case .general: return "📋"
        }
    }

    // MARK: - Testing Helpers

    /// Log all categories for testing
    static func logTestMessages() {
        debug("Debug message test", category: .general)
        info("Info message test", category: .general)
        warning("Warning message test", category: .general)
        error("Error message test", category: .general)
        success("Success message test", category: .general)
        event("Event message test", category: .general)

        // Test each category
        for category in [Category.bluetooth, .ancs, .health, .contacts, .calls, .media, .appIcon, .data, .background, .encryption] {
            info("Testing \(category.rawValue) category", category: category)
        }
    }

    // MARK: - Structured Data Logging

    /// Log device connection state
    static func logDeviceConnection(deviceName: String, state: String, rssi: Int? = nil) {
        var message = "Device '\(deviceName)' state: \(state)"
        if let rssi = rssi {
            message += " | RSSI: \(rssi) dBm"
        }
        event(message, category: .bluetooth)
    }

    /// Log notification received
    static func logNotification(appName: String, title: String, filtered: Bool) {
        let status = filtered ? "FILTERED" : "FORWARDED"
        event("[\(status)] \(appName): \(title)", category: .ancs)
    }

    /// Log health data sync
    static func logHealthSync(type: String, value: Double, unit: String) {
        success("Synced \(type): \(value) \(unit)", category: .health)
    }

    /// Log contact sync
    static func logContactSync(count: Int, operation: String) {
        success("Contact sync \(operation): \(count) contacts", category: .contacts)
    }

    /// Log call event
    static func logCallEvent(state: String, phoneNumber: String? = nil) {
        var message = "Call state: \(state)"
        if let number = phoneNumber {
            message += " | Number: \(number)"
        }
        event(message, category: .calls)
    }

    /// Log media playback
    static func logMediaPlayback(title: String, artist: String, state: String) {
        event("Media: \(state) | \(title) - \(artist)", category: .media)
    }

    /// Log background task
    static func logBackgroundTask(taskId: String, status: String) {
        event("Background task '\(taskId)': \(status)", category: .background)
    }

    /// Log encryption operation
    static func logEncryption(operation: String, dataSize: Int) {
        debug("Encryption \(operation): \(dataSize) bytes", category: .encryption)
    }
}

// MARK: - Convenience Extensions

extension AppLogger {
    /// Log Bluetooth scanning
    static func logBluetoothScan(started: Bool) {
        if started {
            event("Bluetooth scan STARTED", category: .bluetooth)
        } else {
            event("Bluetooth scan STOPPED", category: .bluetooth)
        }
    }

    /// Log data persistence
    static func logDataPersistence(operation: String, entityType: String, count: Int? = nil) {
        var message = "Data \(operation): \(entityType)"
        if let count = count {
            message += " (count: \(count))"
        }
        success(message, category: .data)
    }
}
