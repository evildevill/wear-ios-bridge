import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.dismiss) var dismiss

    @StateObject private var notificationManager = NotificationManager.shared
    @StateObject private var healthKitManager = HealthKitManager.shared

    @State private var currentPage = 0

    var body: some View {
        ZStack {
            GlassTheme.backgroundGradient(isDark: themeManager.isDarkMode)
                .ignoresSafeArea()

            TabView(selection: $currentPage) {
                // Page 1: Welcome
                WelcomePage()
                    .tag(0)

                // Page 2: Bluetooth
                BluetoothPermissionPage()
                    .tag(1)

                // Page 3: Notifications
                NotificationPermissionPage(
                    notificationManager: notificationManager,
                    onContinue: { currentPage = 3 }
                )
                .tag(2)

                // Page 4: HealthKit
                HealthKitPermissionPage(
                    healthKitManager: healthKitManager,
                    onContinue: { currentPage = 4 }
                )
                .tag(3)

                // Page 5: All Set
                AllSetPage(onComplete: completeOnboarding)
                    .tag(4)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))
        }
    }

    private func completeOnboarding() {
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
        dismiss()
    }
}

// MARK: - Welcome Page

struct WelcomePage: View {
    @EnvironmentObject var themeManager: ThemeManager

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            // App Icon/Logo
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "00C6FF"), Color(hex: "0072FF")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 120, height: 120)
                    .shadow(color: Color(hex: "00C6FF").opacity(0.5), radius: 20)

                Image(systemName: "applewatch")
                    .font(.system(size: 60, weight: .light))
                    .foregroundColor(.white)
            }

            VStack(spacing: 12) {
                Text("Welcome to")
                    .font(.title2)
                    .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))

                Text("iPhone Bridge")
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
                    .multilineTextAlignment(.center)
            }

            Text("Connect an already-set-up Wear OS watch to your iPhone for notifications, health sync, contacts, and Apple Music controls.")
                .font(.body)
                .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            Spacer()

            VStack(spacing: 16) {
                FeatureRow(
                    icon: "bell.fill",
                    title: "Notification Forwarding",
                    color: .orange
                )

                FeatureRow(
                    icon: "heart.fill",
                    title: "Health Data Sync",
                    color: .red
                )

                FeatureRow(
                    icon: "antenna.radiowaves.left.and.right",
                    title: "Bluetooth Connection",
                    color: Color(hex: "00C6FF")
                )
            }
            .padding(.horizontal, 32)

            Spacer()

            Text("Swipe to continue")
                .font(.subheadline)
                .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                .padding(.bottom, 40)
        }
    }
}

struct FeatureRow: View {
    let icon: String
    let title: String
    let color: Color
    @EnvironmentObject var themeManager: ThemeManager

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundColor(color)
                .frame(width: 40)

            Text(title)
                .font(.body)
                .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))

            Spacer()
        }
        .padding()
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Bluetooth Permission Page

struct BluetoothPermissionPage: View {
    @EnvironmentObject var themeManager: ThemeManager

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color(hex: "00C6FF").opacity(0.2))
                    .frame(width: 120, height: 120)

                Image(systemName: "antenna.radiowaves.left.and.right")
                    .font(.system(size: 60, weight: .light))
                    .foregroundColor(Color(hex: "00C6FF"))
            }

            VStack(spacing: 12) {
                Text("Bluetooth Access")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))

                Text("Required for the watch to discover this iPhone and maintain the bridge")
                    .font(.body)
                    .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }

            Spacer()

            VStack(alignment: .leading, spacing: 16) {
                PermissionBenefit(
                    icon: "checkmark.circle.fill",
                    text: "Advertise a private app service to the watch"
                )

                PermissionBenefit(
                    icon: "checkmark.circle.fill",
                    text: "Maintain stable connection for data transfer"
                )

                PermissionBenefit(
                    icon: "checkmark.circle.fill",
                    text: "Enable background syncing"
                )
            }
            .padding(.horizontal, 40)

            Spacer()

            VStack(spacing: 12) {
                Text("iOS may request Bluetooth access as soon as the bridge starts.")
                    .font(.caption)
                    .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)

                Text("Swipe to continue")
                    .font(.subheadline)
                    .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
            }
            .padding(.bottom, 40)
        }
    }
}

// MARK: - Notification Permission Page

struct NotificationPermissionPage: View {
    @EnvironmentObject var themeManager: ThemeManager
    @ObservedObject var notificationManager: NotificationManager
    let onContinue: () -> Void

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.2))
                    .frame(width: 120, height: 120)

                Image(systemName: "bell.fill")
                    .font(.system(size: 60, weight: .light))
                    .foregroundColor(.orange)
            }

            VStack(spacing: 12) {
                Text("Notifications")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))

                Text("Allow this app to send setup and test alerts. Full iPhone notification forwarding also requires Share System Notifications after pairing.")
                    .font(.body)
                    .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }

            Spacer()

            VStack(alignment: .leading, spacing: 16) {
                PermissionBenefit(
                    icon: "checkmark.circle.fill",
                    text: "Verify notification setup during pairing"
                )

                PermissionBenefit(
                    icon: "checkmark.circle.fill",
                    text: "Send test alerts from the iPhone app"
                )

                PermissionBenefit(
                    icon: "checkmark.circle.fill",
                    text: "Use Share System Notifications for full forwarding"
                )
            }
            .padding(.horizontal, 40)

            Spacer()

            if notificationManager.isAuthorized {
                VStack(spacing: 12) {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Text("Notifications Enabled")
                            .foregroundColor(.green)
                    }
                    .font(.subheadline)

                    Text("Swipe to continue")
                        .font(.subheadline)
                        .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                }
                .padding(.bottom, 40)
            } else {
                VStack(spacing: 16) {
                    Button(action: {
                        notificationManager.requestAuthorization()
                    }) {
                        HStack {
                            Image(systemName: "bell.badge.fill")
                            Text("Enable Notifications")
                            Spacer()
                            Image(systemName: "arrow.right")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding()
                        .background(
                            LinearGradient(
                                colors: [.orange, .red],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .shadow(color: .orange.opacity(0.3), radius: 10)
                    }

                    Button(action: onContinue) {
                        Text("Skip for now")
                            .font(.subheadline)
                            .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                    }
                }
                .padding(.horizontal, 40)
                .padding(.bottom, 40)
            }
        }
    }
}

// MARK: - HealthKit Permission Page

struct HealthKitPermissionPage: View {
    @EnvironmentObject var themeManager: ThemeManager
    @ObservedObject var healthKitManager: HealthKitManager
    let onContinue: () -> Void

    @State private var showErrorAlert = false
    @State private var errorMessage = ""

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color.red.opacity(0.2))
                    .frame(width: 120, height: 120)

                Image(systemName: "heart.fill")
                    .font(.system(size: 60, weight: .light))
                    .foregroundColor(.red)
            }

            VStack(spacing: 12) {
                Text("Health Data")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))

                Text("Sync your fitness data from WearOS to Apple Health")
                    .font(.body)
                    .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }

            Spacer()

            VStack(alignment: .leading, spacing: 16) {
                PermissionBenefit(
                    icon: "checkmark.circle.fill",
                    text: "Track steps, heart rate, and workouts"
                )

                PermissionBenefit(
                    icon: "checkmark.circle.fill",
                    text: "View all your health data in one place"
                )

                PermissionBenefit(
                    icon: "checkmark.circle.fill",
                    text: "Automatic sync in the background"
                )
            }
            .padding(.horizontal, 40)

            Spacer()

            if healthKitManager.isAuthorized {
                VStack(spacing: 12) {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Text("HealthKit Enabled")
                            .foregroundColor(.green)
                    }
                    .font(.subheadline)

                    Text("Swipe to continue")
                        .font(.subheadline)
                        .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                }
                .padding(.bottom, 40)
            } else {
                VStack(spacing: 16) {
                    Button(action: {
                        // Check if running on simulator
                        #if targetEnvironment(simulator)
                        // Show info alert for simulator
                        errorMessage = "HealthKit is not fully supported in the iOS Simulator. This feature will work on a real iPhone. You can skip this for now and test on a physical device later."
                        showErrorAlert = true
                        #else
                        // Real device - request authorization
                        Task {
                            do {
                                try await healthKitManager.requestAuthorization()
                                // Auto-advance after a short delay
                                await MainActor.run {
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                        onContinue()
                                    }
                                }
                            } catch {
                                // Handle error gracefully
                                await MainActor.run {
                                    if error.localizedDescription.contains("not available") {
                                        errorMessage = "HealthKit is not available on this device. You can enable it later in Settings."
                                    } else {
                                        errorMessage = "Unable to enable HealthKit: \(error.localizedDescription)"
                                    }
                                    showErrorAlert = true
                                }
                            }
                        }
                        #endif
                    }) {
                        HStack {
                            Image(systemName: "heart.fill")
                            Text("Enable HealthKit")
                            Spacer()
                            Image(systemName: "arrow.right")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding()
                        .background(
                            LinearGradient(
                                colors: [.red, .pink],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .shadow(color: .red.opacity(0.3), radius: 10)
                    }

                    Button(action: onContinue) {
                        Text("Skip for now")
                            .font(.subheadline)
                            .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                    }
                }
                .padding(.horizontal, 40)
                .padding(.bottom, 40)
            }
        }
        .alert("HealthKit Unavailable", isPresented: $showErrorAlert) {
            Button("OK") {
                onContinue()
            }
        } message: {
            Text(errorMessage)
        }
    }
}

// MARK: - All Set Page

struct AllSetPage: View {
    @EnvironmentObject var themeManager: ThemeManager
    let onComplete: () -> Void

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color.green.opacity(0.3), Color.green.opacity(0.1)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 120, height: 120)

                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 70, weight: .light))
                    .foregroundColor(.green)
            }

            VStack(spacing: 12) {
                Text("You're All Set!")
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))

                Text("Open the companion app on your watch to connect it to this iPhone")
                    .font(.body)
                    .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }

            Spacer()

            VStack(spacing: 20) {
                NextStepCard(
                    icon: "1.circle.fill",
                    title: "Finish Watch Setup",
                    description: "Modern watches may need a one-time Android setup"
                )

                NextStepCard(
                    icon: "2.circle.fill",
                    title: "Open iPhone Bridge",
                    description: "Start the companion app on the Wear OS watch"
                )

                NextStepCard(
                    icon: "3.circle.fill",
                    title: "Enable Notification Sharing",
                    description: "Turn it on for the watch in iPhone Bluetooth settings"
                )
            }
            .padding(.horizontal, 32)

            Spacer()

            Button(action: onComplete) {
                HStack {
                    Text("Get Started")
                    Image(systemName: "arrow.right")
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(
                    LinearGradient(
                        colors: [Color(hex: "00C6FF"), Color(hex: "0072FF")],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .shadow(color: Color(hex: "00C6FF").opacity(0.3), radius: 10)
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 40)
        }
    }
}

struct NextStepCard: View {
    let icon: String
    let title: String
    let description: String
    @EnvironmentObject var themeManager: ThemeManager

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundColor(Color(hex: "00C6FF"))
                .frame(width: 40)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))

                Text(description)
                    .font(.caption)
                    .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
            }

            Spacer()
        }
        .padding()
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Permission Benefit Row

struct PermissionBenefit: View {
    let icon: String
    let text: String
    @EnvironmentObject var themeManager: ThemeManager

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.green)
                .font(.system(size: 18))

            Text(text)
                .font(.subheadline)
                .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))

            Spacer()
        }
    }
}

#Preview {
    OnboardingView()
        .environmentObject(ThemeManager.shared)
}
