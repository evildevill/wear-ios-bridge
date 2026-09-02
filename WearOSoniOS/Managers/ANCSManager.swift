import Foundation
import UserNotifications
import Combine
import CoreBluetooth
import UIKit
import OSLog

/// Manages the "Share System Notifications" setup and handles resources for the Watch.
/// Note: This manager DOES NOT read notifications directly (as that's impossible on iOS).
/// Instead, it helps the user set up the system-level ANCS connection and provides
/// resources (like App Icons) that the Watch requests.
final class ANCSManager: NSObject, ObservableObject, @unchecked Sendable {
    static let shared = ANCSManager()

    // MARK: - Published Properties
    @Published var isSystemShareEnabled: Bool = false
    @Published var lastIconRequest: String?
    @Published var lastIconSent: Date?
    @Published var lastDiagnostics: ANCSDiagnostics = ANCSDiagnostics(isReady: false, messages: [])

    // MARK: - Services
    private let appIconService = AppIconService.shared

    // MARK: - Initialization
    
    private override init() {
        super.init()
    }

    // MARK: - Setup Verification
    
    /// Checks if the connected device has likely enabled "Share System Notifications"
    /// We can't check this directly via API, but we can infer it if the watch
    /// successfully subscribed to the ANCS GATT service (which the watch reports back).
    func updateSystemShareStatus(_ enabled: Bool) {
        DispatchQueue.main.async {
            self.isSystemShareEnabled = enabled
        }

        let status = enabled ? "ENABLED" : "DISABLED"
        AppLogger.event("System Share Notifications status: \(status)", category: .ancs)

        if enabled {
            AppLogger.success("ANCS connection established - notifications will be forwarded", category: .ancs)
        } else {
            AppLogger.warning("ANCS not enabled - user may need to configure Bluetooth settings", category: .ancs)
        }
    }

    // MARK: - Watch Request Handling
    
    /// Handles a request from the Watch for a specific app icon
    /// - Parameter bundleId: The bundle identifier (e.g., "com.whatsapp")
    func handleIconRequest(for bundleId: String, replyHandler: @escaping (Data) -> Void) {
        AppLogger.event("Watch requested app icon for: \(bundleId)", category: .appIcon)

        DispatchQueue.main.async {
            self.lastIconRequest = bundleId
        }

        Task {
            if let iconData = await appIconService.getIcon(for: bundleId) {
                AppLogger.success("Sending icon for '\(bundleId)' (\(iconData.count) bytes)", category: .appIcon)
                replyHandler(iconData)

                DispatchQueue.main.async {
                    self.lastIconSent = Date()
                }
            } else {
                AppLogger.warning("Icon not found for '\(bundleId)' - sending empty data", category: .appIcon)
                // Send an empty response or error packet if needed
                // For now, we just don't reply or reply with empty data
                replyHandler(Data())
            }
        }
    }
    
    // MARK: - User Instructions
    
    /// Returns true if the user likely needs to be shown the setup guide
    var needsSetup: Bool {
        BluetoothManager.shared.hasActiveConnection && !isSystemShareEnabled
    }
    
    // MARK: - Diagnostics

    func runDiagnostics(
        bluetoothState: CBManagerState,
        notificationAuthorized: Bool,
        hasActiveConnection: Bool
    ) -> ANCSDiagnostics {
        var blockers: [String] = []

        if bluetoothState != .poweredOn {
            blockers.append("Bluetooth is not powered on")
        }

        if !hasActiveConnection {
            blockers.append("No secure watch connection")
        }

        if !isSystemShareEnabled {
            blockers.append("Share System Notifications is not confirmed")
        }

        let isReady = blockers.isEmpty
        var messages = isReady ? ["System notification sharing is ready"] : blockers
        if !notificationAuthorized {
            messages.append("Local test alerts are disabled; system forwarding can still work")
        }

        let snapshot = ANCSDiagnostics(
            isReady: isReady,
            messages: messages
        )

        DispatchQueue.main.async {
            self.lastDiagnostics = snapshot
        }

        return snapshot
    }
}

struct ANCSDiagnostics {
    let isReady: Bool
    let messages: [String]
}
