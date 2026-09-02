import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var bluetoothManager: BluetoothManager
    @EnvironmentObject var themeManager: ThemeManager
    @ObservedObject private var healthKitManager = HealthKitManager.shared
    @ObservedObject private var notificationManager = NotificationManager.shared
    @ObservedObject private var ancsManager = ANCSManager.shared
    @State private var showingOnboarding = false
    @State private var showingResetAlert = false
    @State private var showingLogTestResult = false
    @State private var logTestMessage = ""
    @State private var diagnostics = ANCSDiagnostics(isReady: false, messages: [])
    @AppStorage("allowOnlineIconLookup") private var allowOnlineIconLookup = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 24) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Settings")
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
                        Text("Customize your experience")
                            .font(.subheadline)
                            .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                    }
                    Spacer()
                }
                .padding(.horizontal, 24)
                .padding(.top, 20)

                // Appearance Settings
                VStack(alignment: .leading, spacing: 16) {
                    Text("Appearance")
                        .font(.headline)
                        .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                        .padding(.horizontal, 24)

                    VStack(spacing: 12) {
                        SettingsRow(
                            icon: themeManager.isDarkMode ? "moon.fill" : "sun.max.fill",
                            title: "Theme",
                            value: themeManager.isDarkMode ? "Dark" : "Light",
                            color: themeManager.isDarkMode ? .purple : .orange
                        ) {
                            themeManager.isDarkMode.toggle()
                        }
                    }
                    .padding(.horizontal, 24)
                }

                // Connection Settings
                VStack(alignment: .leading, spacing: 16) {
                    Text("Connection")
                        .font(.headline)
                        .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                        .padding(.horizontal, 24)

                    VStack(spacing: 12) {
                        SettingsInfoRow(
                            icon: "antenna.radiowaves.left.and.right",
                            title: "Bluetooth",
                            value: bluetoothManager.hasActiveConnection ? "Connected" : (bluetoothManager.isAdvertising ? "Waiting" : "Unavailable"),
                            color: Color(hex: "00C6FF")
                        )

                        SettingsInfoRow(
                            icon: "heart.text.square.fill",
                            title: "Health Data Sync",
                            value: bluetoothManager.healthDataSyncEnabled ? "Receiving" : "Waiting",
                            color: .pink
                        )
                    }
                    .padding(.horizontal, 24)
                }

                // Permissions Settings
                VStack(alignment: .leading, spacing: 16) {
                    Text("Permissions")
                        .font(.headline)
                        .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                        .padding(.horizontal, 24)

                    VStack(spacing: 12) {
                        // Notifications
                        SettingsInfoRow(
                            icon: "bell.fill",
                            title: "Local Test Alerts",
                            value: notificationManager.isAuthorized ? "Enabled" : "Disabled",
                            color: .orange
                        )

                        if !notificationManager.isAuthorized {
                            Button(action: {
                                notificationManager.requestAuthorization()
                            }) {
                                HStack {
                                    Image(systemName: "bell.badge.fill")
                                    Text("Enable Notifications")
                                    Spacer()
                                    Image(systemName: "arrow.right")
                                }
                                .font(.subheadline)
                                .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
                                .padding()
                                .background(.ultraThinMaterial)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                            }
                        }

                        SettingsToggleRow(
                            icon: "app.badge.fill",
                            title: "Online App Icons",
                            color: .cyan,
                            isOn: $allowOnlineIconLookup
                        )

                        // HealthKit
                        SettingsInfoRow(
                            icon: "heart.fill",
                            title: "HealthKit",
                            value: healthKitManager.isAuthorized ? "Enabled" : "Disabled",
                            color: .red
                        )

                        if !healthKitManager.isAuthorized {
                            Button(action: {
                                #if targetEnvironment(simulator)
                                // Show alert for simulator
                                print("⚠️ HealthKit is not fully supported in the iOS Simulator")
                                #else
                                // Real device - request authorization
                                Task {
                                    do {
                                        try await healthKitManager.requestAuthorization()
                                    } catch {
                                        // Handle error
                                        print("HealthKit authorization error: \(error.localizedDescription)")
                                    }
                                }
                                #endif
                            }) {
                                HStack {
                                    Image(systemName: "heart.fill")
                                    Text("Enable HealthKit Access")
                                    Spacer()
                                    Image(systemName: "arrow.right")
                                }
                                .font(.subheadline)
                                .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
                                .padding()
                                .background(.ultraThinMaterial)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                            }
                        }
                    }
                    .padding(.horizontal, 24)
                }

                // Diagnostics
                VStack(alignment: .leading, spacing: 16) {
                    Text("Diagnostics")
                        .font(.headline)
                        .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                        .padding(.horizontal, 24)

                    VStack(spacing: 12) {
                        SettingsInfoRow(
                            icon: diagnostics.isReady ? "checkmark.seal.fill" : "exclamationmark.triangle.fill",
                            title: "Notification Path",
                            value: diagnostics.isReady ? "Ready" : "Needs Attention",
                            color: diagnostics.isReady ? .green : .orange
                        )

                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(diagnostics.messages, id: \.self) { message in
                                HStack(spacing: 8) {
                                    Image(systemName: diagnostics.isReady ? "checkmark.circle" : "bolt.horizontal.circle")
                                        .foregroundColor(diagnostics.isReady ? .green : .orange)
                                    Text(message)
                                        .font(.subheadline)
                                        .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
                                }
                            }
                        }
                        .padding()
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 16))

                        Button(action: refreshDiagnostics) {
                            HStack {
                                Image(systemName: "arrow.clockwise.circle.fill")
                                    .foregroundColor(.blue)
                                Text("Run Diagnostics")
                                    .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                                    .font(.caption)
                            }
                            .padding()
                            .background(.ultraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                    }
                    .padding(.horizontal, 24)
                }

                // Contact Sync Section
                VStack(alignment: .leading, spacing: 16) {
                    Text("Data Sync")
                        .font(.headline)
                        .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                        .padding(.horizontal, 24)

                    VStack(spacing: 12) {
                        NavigationLink(destination: ContactsSyncView()) {
                            HStack {
                                Image(systemName: "person.2.crop.square.stack.fill")
                                    .foregroundColor(.blue)
                                Text("Contact Sync")
                                    .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                                    .font(.caption)
                            }
                            .padding()
                            .background(.ultraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }

                        NavigationLink(destination: CallControlView()) {
                            HStack {
                                Image(systemName: "phone.fill")
                                    .foregroundColor(.green)
                                Text("Phone Calls")
                                    .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                                    .font(.caption)
                            }
                            .padding()
                            .background(.ultraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }

                        NavigationLink(destination: MediaControlView()) {
                            HStack {
                                Image(systemName: "music.note")
                                    .foregroundColor(.purple)
                                Text("Apple Music")
                                    .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                                    .font(.caption)
                            }
                            .padding()
                            .background(.ultraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                    }
                    .padding(.horizontal, 24)
                }

                // Troubleshooting Section
                VStack(alignment: .leading, spacing: 16) {
                    Text("Help & Support")
                        .font(.headline)
                        .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                        .padding(.horizontal, 24)

                    VStack(spacing: 12) {
                        Button(action: { showingOnboarding = true }) {
                            HStack {
                                Image(systemName: "questionmark.circle.fill")
                                    .foregroundColor(Color(hex: "00C6FF"))
                                Text("Troubleshooting Guide")
                                    .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                                    .font(.caption)
                            }
                            .padding()
                            .background(.ultraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }

                        Button(action: { showingResetAlert = true }) {
                            HStack {
                                Image(systemName: "arrow.counterclockwise.circle.fill")
                                    .foregroundColor(.orange)
                                Text("Reset Onboarding")
                                    .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                                    .font(.caption)
                            }
                            .padding()
                            .background(.ultraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                    }
                    .padding(.horizontal, 24)
                }

                #if DEBUG
                VStack(alignment: .leading, spacing: 16) {
                    Text("Developer")
                        .font(.headline)
                        .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                        .padding(.horizontal, 24)

                    VStack(spacing: 12) {
                        Button(action: testLogging) {
                            HStack {
                                Image(systemName: "ladybug.fill")
                                    .foregroundColor(.red)
                                Text("Test Logging System")
                                    .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
                                Spacer()
                                Image(systemName: "play.fill")
                                    .foregroundColor(.green)
                                    .font(.caption)
                            }
                            .padding()
                            .background(.ultraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }

                        Button(action: testIconFetch) {
                            HStack {
                                Image(systemName: "photo.fill")
                                    .foregroundColor(.orange)
                                Text("Test Icon Fetch")
                                    .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
                                Spacer()
                                Image(systemName: "play.fill")
                                    .foregroundColor(.green)
                                    .font(.caption)
                            }
                            .padding()
                            .background(.ultraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                    }
                    .padding(.horizontal, 24)
                }
                #endif

                // App Info
                VStack(alignment: .leading, spacing: 16) {
                    Text("About")
                        .font(.headline)
                        .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                        .padding(.horizontal, 24)

                    VStack(spacing: 12) {
                        SettingsInfoRow(
                            icon: "info.circle.fill",
                            title: "Version",
                            value: appVersion,
                            color: .blue
                        )

                        SettingsInfoRow(
                            icon: "applewatch",
                            title: "WearOS Bridge",
                            value: "iOS Edition",
                            color: Color(hex: "00C6FF")
                        )
                    }
                    .padding(.horizontal, 24)
                }

                Spacer(minLength: 40)
            }
            .padding(.top)
        }
        .sheet(isPresented: $showingOnboarding) {
            NavigationView {
                NotificationTroubleshootView()
            }
        }
        .onAppear {
            refreshDiagnostics()
        }
        .alert("Reset Onboarding", isPresented: $showingResetAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                UserDefaults.standard.removeObject(forKey: "hasCompletedOnboarding")
            }
        } message: {
            Text("This will allow you to go through the onboarding process again the next time you open the app.")
        }
        .alert("Logging Test Complete", isPresented: $showingLogTestResult) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(logTestMessage)
        }
    }

    // MARK: - Developer Functions

    private var appVersion: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(version) (\(build))"
    }

    private func refreshDiagnostics() {
        diagnostics = ancsManager.runDiagnostics(
            bluetoothState: bluetoothManager.bluetoothState,
            notificationAuthorized: notificationManager.isAuthorized,
            hasActiveConnection: bluetoothManager.hasActiveConnection
        )
    }

    private func testLogging() {
        AppLogger.info("🧪 Starting comprehensive logging test...", category: .general)

        // Test all log levels
        AppLogger.debug("Debug message: Testing verbose logging", category: .general)
        AppLogger.info("Info message: Standard operational log", category: .general)
        AppLogger.event("Event message: Important state change logged", category: .general)
        AppLogger.success("Success message: Operation completed successfully", category: .general)
        AppLogger.warning("Warning message: Potential issue detected", category: .general)
        AppLogger.error("Error message: Simulated error for testing", category: .general)

        // Test all categories
        AppLogger.info("Testing Bluetooth category", category: .bluetooth)
        AppLogger.info("Testing ANCS category", category: .ancs)
        AppLogger.info("Testing Health category", category: .health)
        AppLogger.info("Testing Contacts category", category: .contacts)
        AppLogger.info("Testing Calls category", category: .calls)
        AppLogger.info("Testing Media category", category: .media)
        AppLogger.info("Testing AppIcon category", category: .appIcon)
        AppLogger.info("Testing Data category", category: .data)
        AppLogger.info("Testing Background category", category: .background)
        AppLogger.info("Testing Encryption category", category: .encryption)
        AppLogger.info("Testing UI category", category: .ui)

        // Test specialized logging methods
        AppLogger.logDeviceConnection(deviceName: "Test Device", state: "CONNECTED", rssi: -65)
        AppLogger.logNotification(appName: "TestApp", title: "Test Notification", filtered: false)
        AppLogger.logHealthSync(type: "Heart Rate", value: 72, unit: "bpm")
        AppLogger.logContactSync(count: 150, operation: "full sync")
        AppLogger.logCallEvent(state: "ringing", phoneNumber: "555-1234")
        AppLogger.logMediaPlayback(title: "Test Song", artist: "Test Artist", state: "playing")
        AppLogger.logBackgroundTask(taskId: "com.wearosios.test", status: "completed")
        AppLogger.logEncryption(operation: "encrypt", dataSize: 256)

        logTestMessage = "Sent 25+ test log messages to Xcode Console.\n\nCheck the Debug Area (⌘+Shift+Y) to see all logs with emojis and categories!"
        showingLogTestResult = true

        AppLogger.success("🧪 Logging test completed! Check Xcode Console (⌘+Shift+Y)", category: .general)
    }

    private func testIconFetch() {
        AppLogger.info("🧪 Testing app icon fetching...", category: .appIcon)

        Task {
            // Test system app icon
            if let iconData = await AppIconService.shared.getIcon(for: "com.apple.MobileSMS") {
                AppLogger.success("Fetched system icon (Messages): \(iconData.count) bytes", category: .appIcon)
            }

            // Test third-party app (WhatsApp)
            if let iconData = await AppIconService.shared.getIcon(for: "com.whatsapp.WhatsApp") {
                AppLogger.success("Fetched WhatsApp icon from iTunes: \(iconData.count) bytes", category: .appIcon)
            }

            await MainActor.run {
                logTestMessage = "Icon fetch test complete!\n\nCheck Console for detailed results including:\n- System app icons (SF Symbols)\n- Third-party icons (iTunes API)\n- Cache hits/misses"
                showingLogTestResult = true
            }

            AppLogger.success("🧪 Icon fetch test completed! Check Console for details", category: .appIcon)
        }
    }
}

// MARK: - Settings Row Components

struct SettingsRow: View {
    let icon: String
    let title: String
    let value: String
    let color: Color
    let action: () -> Void
    @EnvironmentObject var themeManager: ThemeManager

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundColor(color)
                    .frame(width: 32)

                Text(title)
                    .font(.body)
                    .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))

                Spacer()

                Text(value)
                    .font(.subheadline)
                    .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
            }
            .padding()
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }
}

struct SettingsInfoRow: View {
    let icon: String
    let title: String
    let value: String
    let color: Color
    @EnvironmentObject var themeManager: ThemeManager

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(color)
                .frame(width: 32)

            Text(title)
                .font(.body)
                .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))

            Spacer()

            Text(value)
                .font(.subheadline)
                .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
        }
        .padding()
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct SettingsToggleRow: View {
    let icon: String
    let title: String
    let color: Color
    @Binding var isOn: Bool
    @EnvironmentObject var themeManager: ThemeManager

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(color)
                .frame(width: 32)

            Text(title)
                .font(.body)
                .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))

            Spacer()

            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(Color(hex: "00C6FF"))
        }
        .padding()
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

#Preview {
    SettingsView()
        .environmentObject(BluetoothManager.shared)
        .environmentObject(ThemeManager.shared)
}
