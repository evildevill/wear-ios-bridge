import SwiftUI

struct AncsOnboardingView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var themeManager: ThemeManager
    @State private var currentStep = 0

    let steps: [OnboardingStep] = [
        OnboardingStep(
            title: "Before You Begin",
            description: "The watch must already be through its factory setup. Most modern Wear OS watches require a one-time Android setup before they can run this companion app.",
            icon: "checklist",
            color: .blue
        ),
        OnboardingStep(
            title: "Connect the Bridge",
            description: "Open iPhone Bridge on the watch, allow Bluetooth access, and connect to this iPhone.",
            icon: "applewatch.radiowaves.left.and.right",
            color: .green
        ),
        OnboardingStep(
            title: "Open Bluetooth Settings",
            description: "On iPhone, open Settings, choose Bluetooth, find the watch under My Devices, and tap its info button.",
            icon: "gearshape.fill",
            color: .orange
        ),
        OnboardingStep(
            title: "Enable Notification Sharing",
            description: "Turn on Share System Notifications. The watch will confirm the Apple notification service before this app reports it as ready.",
            icon: "bell.and.waveform.fill",
            color: .purple,
            isImportant: true
        ),
        OnboardingStep(
            title: "Check Notification Previews",
            description: "Notification content follows your iPhone preview privacy setting. Hidden previews may arrive without a title or message.",
            icon: "eye.fill",
            color: .indigo,
            action: .openNotificationSettings
        ),
        OnboardingStep(
            title: "All Set!",
            description: "You're ready to receive notifications on your WearOS watch!",
            icon: "checkmark.circle.fill",
            color: .green
        )
    ]

    var body: some View {
        VStack(spacing: 0) {
            // Progress indicator
            ProgressView(value: Double(currentStep + 1), total: Double(steps.count))
                .padding()

            TabView(selection: $currentStep) {
                ForEach(steps.indices, id: \.self) { index in
                    OnboardingStepView(step: steps[index])
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            // Navigation buttons
            HStack {
                if currentStep > 0 {
                    Button("Back") {
                        withAnimation {
                            currentStep -= 1
                        }
                    }
                    .padding()
                }

                Spacer()

                if currentStep < steps.count - 1 {
                    Button("Next") {
                        withAnimation {
                            currentStep += 1
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .padding()
                } else {
                    Button("Done") {
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                    .padding()
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 20)
        }
        .background(GlassTheme.backgroundGradient(isDark: themeManager.isDarkMode).ignoresSafeArea())
        .navigationTitle("Notification Setup")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct OnboardingStep {
    let title: String
    let description: String
    let icon: String
    let color: Color
    var action: StepAction? = nil
    var isImportant: Bool = false

    enum StepAction {
        case openSettings
        case openNotificationSettings
    }
}

struct OnboardingStepView: View {
    let step: OnboardingStep

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            // Icon
            Image(systemName: step.icon)
                .font(.system(size: 80))
                .foregroundColor(step.color)
                .padding()
                .background(
                    Circle()
                        .fill(step.color.opacity(0.1))
                        .frame(width: 160, height: 160)
                )

            // Title
            Text(step.title)
                .font(.title)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            // Description
            Text(step.description)
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
                .fixedSize(horizontal: false, vertical: true)

            // Important badge
            if step.isImportant {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text("Required Step")
                        .font(.caption)
                        .fontWeight(.semibold)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.orange.opacity(0.1))
                .cornerRadius(8)
            }

            // Action button
            if let action = step.action {
                Button(action: { performAction(action) }) {
                    HStack {
                        Image(systemName: "arrow.up.forward.app.fill")
                        Text("Open \(actionName(action))")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(step.color)
                    .cornerRadius(10)
                }
                .padding(.top, 16)
            }

            Spacer()
        }
        .padding()
    }

    private func actionName(_ action: OnboardingStep.StepAction) -> String {
        switch action {
        case .openSettings:
            return "Settings"
        case .openNotificationSettings:
            return "Notification Settings"
        }
    }

    private func performAction(_ action: OnboardingStep.StepAction) {
        switch action {
        case .openSettings:
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        case .openNotificationSettings:
            if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                UIApplication.shared.open(url)
            }
        }
    }
}

// Notification troubleshooting view
struct NotificationTroubleshootView: View {
    @EnvironmentObject var bluetoothManager: BluetoothManager
    @EnvironmentObject var themeManager: ThemeManager
    @State private var showingOnboarding = false
    @State private var testResult: String?

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "bell.slash.fill")
                            .foregroundColor(.orange)
                        Text("Not receiving notifications?")
                            .font(.headline)
                    }
                    Text("Follow these steps to fix notification syncing.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 8)
            }

            Section("Quick Fixes") {
                TroubleshootingItem(
                    icon: "wifi",
                    title: "Check Bluetooth Connection",
                    description: "Ensure your watch is connected",
                    status: bluetoothManager.hasActiveConnection ? .success : .error
                )

                Button(action: {
                    // Test notification
                    sendTestNotification()
                }) {
                    HStack {
                        Image(systemName: "paperplane.fill")
                            .foregroundColor(.blue)
                        Text("Send Test Notification")
                        Spacer()
                        Image(systemName: "arrow.right")
                            .foregroundColor(.secondary)
                    }
                }
            }

            Section("Common Issues") {
                TroubleshootingItem(
                    icon: "1.circle.fill",
                    title: "Share System Notifications Not Enabled",
                    description: "Go to Bluetooth Settings → Your Watch → Enable \"Share System Notifications\"",
                    action: nil
                )

                TroubleshootingItem(
                    icon: "2.circle.fill",
                    title: "Notification Previews Hidden",
                    description: "Go to Settings → Notifications → Show Previews → Select \"Always\"",
                    action: .openNotificationSettings
                )

                TroubleshootingItem(
                    icon: "3.circle.fill",
                    title: "Low Power Mode",
                    description: "Temporarily disable Low Power Mode while diagnosing an unreliable connection"
                )
            }

            Section {
                Button(action: {
                    showingOnboarding = true
                }) {
                    HStack {
                        Image(systemName: "book.fill")
                        Text("View Full Setup Guide")
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(GlassTheme.backgroundGradient(isDark: themeManager.isDarkMode).ignoresSafeArea())
        .navigationTitle("Troubleshooting")
        .sheet(isPresented: $showingOnboarding) {
            NavigationView {
                AncsOnboardingView()
            }
        }
        .alert("Test Notification", isPresented: Binding(
            get: { testResult != nil },
            set: { if !$0 { testResult = nil } }
        )) {
            Button("OK", role: .cancel) { testResult = nil }
        } message: {
            Text(testResult ?? "")
        }
    }

    private func sendTestNotification() {
        Task {
            do {
                try await NotificationManager.shared.sendTestNotification()
                await MainActor.run {
                    testResult = "A test alert will appear in two seconds. Check the watch as well as the iPhone."
                }
            } catch {
                await MainActor.run {
                    testResult = error.localizedDescription
                }
            }
        }
    }
}

struct TroubleshootingItem: View {
    let icon: String
    let title: String
    let description: String
    var status: Status? = nil
    var action: OnboardingStep.StepAction? = nil

    enum Status {
        case success
        case error
        case warning

        var color: Color {
            switch self {
            case .success: return .green
            case .error: return .red
            case .warning: return .orange
            }
        }

        var icon: String {
            switch self {
            case .success: return "checkmark.circle.fill"
            case .error: return "xmark.circle.fill"
            case .warning: return "exclamationmark.triangle.fill"
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(status?.color ?? .blue)
                    .frame(width: 24)

                Text(title)
                    .font(.headline)

                Spacer()

                if let status = status {
                    Image(systemName: status.icon)
                        .foregroundColor(status.color)
                }

                if action != nil {
                    Button(action: { performAction() }) {
                        Image(systemName: "arrow.up.forward.app")
                            .foregroundColor(.blue)
                    }
                }
            }

            Text(description)
                .font(.caption)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 4)
    }

    private func performAction() {
        guard let action = action else { return }

        switch action {
        case .openSettings:
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        case .openNotificationSettings:
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        }
    }
}

#Preview {
    NavigationView {
        AncsOnboardingView()
    }
}

#Preview("Troubleshooting") {
    NavigationView {
        NotificationTroubleshootView()
            .environmentObject(BluetoothManager.shared)
    }
}
