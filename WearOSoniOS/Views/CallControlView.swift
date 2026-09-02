import SwiftUI

struct CallControlView: View {
    @StateObject private var callManager = CallManager.shared
    @StateObject private var themeManager = ThemeManager.shared

    var body: some View {
        ZStack {
            GlassTheme.backgroundGradient(isDark: themeManager.isDarkMode).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    headerSection

                    // Active Call Section
                    if callManager.hasActiveCall, let call = callManager.currentCall {
                        activeCallSection(call: call)
                    } else {
                        noActiveCallSection
                    }

                    // Recent Calls Section
                    if !callManager.recentCalls.isEmpty {
                        recentCallsSection
                    }

                    // Statistics Section
                    statisticsSection

                    Spacer(minLength: 40)
                }
                .padding()
            }
        }
    }

    // MARK: - Header Section

    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "phone.fill")
                .font(.system(size: 60))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.green, .cyan],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Text("Phone Calls")
                .font(.title.bold())
                .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))

            Text("Monitor call state and forward call alerts to your watch")
                .font(.subheadline)
                .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                .multilineTextAlignment(.center)
        }
        .padding(.top, 20)
    }

    // MARK: - Active Call Section

    private func activeCallSection(call: CallManager.CallInfo) -> some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Active Call")
                        .font(.headline)
                        .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))

                    Text(call.state.rawValue.capitalized)
                        .font(.subheadline)
                        .foregroundColor(stateColor(for: call.state))
                }

                Spacer()

                Image(systemName: callIcon(for: call.direction))
                    .font(.title2)
                    .foregroundColor(call.direction == .incoming ? .green : .blue)
            }
            .padding()
            .background(.ultraThinMaterial)
            .cornerRadius(12)

            // Call Details
            VStack(spacing: 12) {
                HStack {
                    Image(systemName: "person.fill")
                        .foregroundColor(.blue)

                    Text(call.contactName ?? call.phoneNumber ?? "Unknown")
                        .font(.headline)
                        .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))

                    Spacer()
                }

                if let phoneNumber = call.phoneNumber, call.contactName != nil {
                    HStack {
                        Image(systemName: "phone.fill")
                            .foregroundColor(.gray)

                        Text(phoneNumber)
                            .font(.subheadline)
                            .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))

                        Spacer()
                    }
                }

                HStack {
                    Image(systemName: "clock.fill")
                        .foregroundColor(.purple)

                    Text("Started: \(formatTime(call.startTime))")
                        .font(.subheadline)
                        .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))

                    Spacer()
                }

                if call.wasSentToWatch {
                    HStack {
                        Image(systemName: "applewatch")
                            .foregroundColor(.green)

                        Text("Forwarded to watch")
                            .font(.caption)
                            .foregroundColor(.green)

                        Spacer()
                    }
                }
            }
            .padding()
            .background(.ultraThinMaterial)
            .cornerRadius(12)
        }
    }

    // MARK: - No Active Call Section

    private var noActiveCallSection: some View {
        VStack(spacing: 16) {
            Image(systemName: "phone.badge.checkmark")
                .font(.system(size: 50))
                .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))

            Text("No Active Calls")
                .font(.headline)
                .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))

            Text("Call notifications will appear here and be forwarded to your watch")
                .font(.subheadline)
                .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .padding(40)
        .background(.ultraThinMaterial)
        .cornerRadius(16)
    }

    // MARK: - Recent Calls Section

    private var recentCallsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Recent Calls")
                .font(.headline)
                .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
                .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 8) {
                ForEach(Array(callManager.recentCalls.prefix(10))) { call in
                    callHistoryRow(call: call)
                }
            }
        }
    }

    private func callHistoryRow(call: CallManager.CallInfo) -> some View {
        HStack(spacing: 12) {
            Image(systemName: callIcon(for: call.direction))
                .font(.title3)
                .foregroundColor(call.direction == .incoming ? .green : .blue)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 4) {
                Text(call.contactName ?? call.phoneNumber ?? "Unknown")
                    .font(.subheadline.bold())
                    .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))

                Text("\(call.direction.rawValue.capitalized) • \(formatDate(call.startTime))")
                    .font(.caption)
                    .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
            }

            Spacer()

            if let duration = call.duration {
                Text(formatDuration(duration))
                    .font(.caption)
                    .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
            } else {
                Image(systemName: "phone.badge.waveform")
                    .foregroundColor(.orange)
            }
        }
        .padding(12)
        .background(.ultraThinMaterial)
        .cornerRadius(10)
    }

    // MARK: - Statistics Section

    private var statisticsSection: some View {
        VStack(spacing: 16) {
            Text("Statistics")
                .font(.headline)
                .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
                .frame(maxWidth: .infinity, alignment: .leading)

            let stats = callManager.getCallStats()

            HStack(spacing: 12) {
                statCard(
                    title: "Total",
                    value: "\(stats.total)",
                    icon: "phone.fill",
                    color: .blue
                )

                statCard(
                    title: "Incoming",
                    value: "\(stats.incoming)",
                    icon: "phone.arrow.down.left.fill",
                    color: .green
                )

                statCard(
                    title: "Outgoing",
                    value: "\(stats.outgoing)",
                    icon: "phone.arrow.up.right.fill",
                    color: .purple
                )
            }
        }
    }

    private func statCard(title: String, value: String, icon: String, color: Color) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)

            Text(value)
                .font(.title2.bold())
                .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))

            Text(title)
                .font(.caption)
                .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(.ultraThinMaterial)
        .cornerRadius(12)
    }

    // MARK: - Helper Methods

    private func callIcon(for direction: CallManager.CallInfo.CallDirection) -> String {
        switch direction {
        case .incoming:
            return "phone.arrow.down.left.fill"
        case .outgoing:
            return "phone.arrow.up.right.fill"
        }
    }

    private func stateColor(for state: CallManager.CallInfo.CallState) -> Color {
        switch state {
        case .ringing:
            return .orange
        case .connecting:
            return .yellow
        case .connected:
            return .green
        case .ended:
            return .gray
        case .failed:
            return .red
        }
    }

    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

#Preview {
    CallControlView()
}
