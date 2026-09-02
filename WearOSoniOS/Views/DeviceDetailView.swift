import SwiftUI

struct DeviceDetailView: View {
    @EnvironmentObject private var bluetoothManager: BluetoothManager
    @EnvironmentObject private var themeManager: ThemeManager
    @ObservedObject private var healthKitManager = HealthKitManager.shared
    @ObservedObject private var contactsManager = ContactsManager.shared
    @ObservedObject private var ancsManager = ANCSManager.shared

    private var watchName: String {
        bluetoothManager.connectedDevice?.name ?? bluetoothManager.connectedWatchName
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                header
                deviceSummary
                healthGrid
                systemStatus
                syncActions
            }
            .padding(.vertical, 18)
            .padding(.bottom, 32)
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("Connected Watch")
                    .font(.caption)
                    .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                Text(watchName)
                    .font(.title2.bold())
                    .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
            }
            Spacer()
            Button {
                bluetoothManager.restartBridgeConnection()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .frame(width: 36, height: 36)
            }
            .buttonStyle(.bordered)
            .accessibilityLabel("Restart bridge connection")
        }
        .padding(.horizontal, 24)
    }

    private var deviceSummary: some View {
        HStack(spacing: 18) {
            Image(systemName: "applewatch.watchface")
                .font(.system(size: 46, weight: .light))
                .foregroundStyle(GlassTheme.accentGradient)
                .frame(width: 76, height: 76)
                .background(Color(hex: "00C6FF").opacity(0.1))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 7) {
                Text(bluetoothManager.connectedWatchModel ?? "Wear OS")
                    .font(.headline)
                    .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
                Label("Encrypted connection", systemImage: "lock.fill")
                    .font(.subheadline)
                    .foregroundColor(GlassTheme.success)
                if let date = bluetoothManager.lastMessageDate {
                    Text("Last activity \(date.formatted(.relative(presentation: .named)))")
                        .font(.caption)
                        .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                }
            }
            Spacer()
        }
        .padding(.horizontal, 24)
    }

    private var healthGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            MetricTile(icon: "heart.fill", title: "Heart Rate", value: formatted(healthKitManager.latestHeartRate), unit: "bpm", color: .red)
            MetricTile(icon: "figure.walk", title: "Steps", value: whole(healthKitManager.todaySteps), unit: "today", color: .green)
            MetricTile(icon: "flame.fill", title: "Calories", value: whole(healthKitManager.todayCalories), unit: "kcal", color: .orange)
            MetricTile(icon: "location.fill", title: "Distance", value: String(format: "%.2f", healthKitManager.todayDistanceMeters / 1_000), unit: "km", color: .cyan)
        }
        .padding(.horizontal, 24)
    }

    private var systemStatus: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("System Status")
                .font(.headline)
                .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))

            StatusRow(
                icon: "heart.text.square.fill",
                title: "Apple Health",
                status: healthStatus,
                active: healthKitManager.isAuthorized && healthKitManager.syncStatus != .error
            )
            StatusRow(
                icon: "bell.badge.fill",
                title: "Notifications",
                status: ancsManager.isSystemShareEnabled ? "Sharing" : "Setup needed",
                active: ancsManager.isSystemShareEnabled
            )
            StatusRow(
                icon: "person.2.fill",
                title: "Contacts",
                status: contactsManager.lastSyncDate == nil ? "Not synced" : "\(contactsManager.syncedContacts) synced",
                active: contactsManager.contactPermissionGranted && contactsManager.lastSyncDate != nil
            )
            StatusRow(
                icon: "battery.100",
                title: "Watch Battery",
                status: bluetoothManager.connectedWatchBatteryLevel.map { "\($0)%" } ?? "Unavailable",
                active: bluetoothManager.connectedWatchBatteryLevel != nil
            )
        }
        .padding(.horizontal, 24)
    }

    private var syncActions: some View {
        VStack(spacing: 12) {
            Button {
                Task {
                    do {
                        if !contactsManager.contactPermissionGranted {
                            try await contactsManager.requestPermission()
                        }
                        try await contactsManager.performFullSync()
                    } catch {
                        AppLogger.error("Manual contact sync failed", category: .contacts, error: error)
                    }
                }
            } label: {
                Label(contactsManager.isSyncing ? "Syncing Contacts..." : "Sync Contacts", systemImage: "arrow.triangle.2.circlepath")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .tint(Color(hex: "0072FF"))
            .disabled(contactsManager.isSyncing || !bluetoothManager.isSecureSessionReady)
        }
        .padding(.horizontal, 24)
    }

    private var healthStatus: String {
        switch healthKitManager.syncStatus {
        case .idle: return healthKitManager.isAuthorized ? "Ready" : "Permission needed"
        case .syncing: return "Importing..."
        case .success: return "Up to date"
        case .error: return "Import failed"
        }
    }

    private func formatted(_ value: Double?) -> String {
        value.map { String(Int($0.rounded())) } ?? "--"
    }

    private func whole(_ value: Double) -> String {
        value > 0 ? value.formatted(.number.precision(.fractionLength(0))) : "--"
    }
}

private struct MetricTile: View {
    let icon: String
    let title: String
    let value: String
    let unit: String
    let color: Color
    @EnvironmentObject private var themeManager: ThemeManager

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: icon)
                .font(.caption)
                .foregroundColor(color)
                .lineLimit(1)
            Text(value)
                .font(.title2.bold())
                .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
            Text(unit)
                .font(.caption2)
                .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .glassEffect(cornerRadius: 8)
    }
}

private struct StatusRow: View {
    let icon: String
    let title: String
    let status: String
    let active: Bool
    @EnvironmentObject private var themeManager: ThemeManager

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(active ? GlassTheme.success : .secondary)
                .frame(width: 24)
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
            Spacer()
            Text(status)
                .font(.caption)
                .foregroundColor(active ? GlassTheme.success : GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                .multilineTextAlignment(.trailing)
        }
        .padding(12)
        .glassEffect(cornerRadius: 8)
    }
}
