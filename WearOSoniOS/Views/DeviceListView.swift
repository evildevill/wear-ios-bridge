import SwiftUI

struct DeviceListView: View {
    @EnvironmentObject private var bluetoothManager: BluetoothManager
    @EnvironmentObject private var themeManager: ThemeManager
    @State private var showingGuide = false

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                header
                connectionIllustration
                instructions
                actions

                if let error = bluetoothManager.errorMessage {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .font(.subheadline)
                        .foregroundColor(GlassTheme.error)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }
            }
            .padding(.bottom, 40)
        }
        .sheet(isPresented: $showingGuide) {
            PairingGuideView()
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("iPhone Bridge")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
                Text(bluetoothManager.connectionStatus)
                    .font(.subheadline)
                    .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
            }
            Spacer()
            Circle()
                .fill(bluetoothManager.isAdvertising ? GlassTheme.success : GlassTheme.error)
                .frame(width: 10, height: 10)
                .accessibilityLabel(bluetoothManager.isAdvertising ? "Bridge available" : "Bridge unavailable")
        }
        .padding(.horizontal, 24)
        .padding(.top, 20)
    }

    private var connectionIllustration: some View {
        ZStack {
            Circle()
                .stroke(Color(hex: "00C6FF").opacity(0.18), lineWidth: 1)
                .frame(width: 190, height: 190)
            Circle()
                .fill(Color(hex: "00C6FF").opacity(0.12))
                .frame(width: 130, height: 130)
            Image(systemName: bluetoothManager.isAdvertising ? "antenna.radiowaves.left.and.right" : "antenna.radiowaves.left.and.right.slash")
                .font(.system(size: 54, weight: .light))
                .foregroundStyle(GlassTheme.accentGradient)
        }
        .accessibilityHidden(true)
    }

    private var instructions: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(bluetoothManager.isAdvertising ? "Waiting for your watch" : "Bluetooth is not ready")
                .font(.title2.bold())
                .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
                .frame(maxWidth: .infinity, alignment: .center)

            instructionRow(number: "1", text: "Finish the watch's initial setup and install iPhone Bridge on the watch.")
            instructionRow(number: "2", text: "Open iPhone Bridge on the watch and allow Bluetooth access.")
            instructionRow(number: "3", text: "The watch connects automatically. Tap Reconnect there if it needs another attempt.")
        }
        .padding(.horizontal, 28)
    }

    private func instructionRow(number: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Text(number)
                .font(.caption.bold())
                .foregroundColor(.white)
                .frame(width: 26, height: 26)
                .background(Color(hex: "0072FF"))
                .clipShape(Circle())
            Text(text)
                .font(.subheadline)
                .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var actions: some View {
        VStack(spacing: 12) {
            Button {
                bluetoothManager.startAdvertising()
            } label: {
                Label("Make iPhone Discoverable", systemImage: "dot.radiowaves.left.and.right")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .tint(Color(hex: "0072FF"))
            .disabled(bluetoothManager.bluetoothState != .poweredOn || bluetoothManager.isAdvertising)

            Button {
                showingGuide = true
            } label: {
                Label("Setup Guide", systemImage: "book.closed.fill")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.bordered)
        }
        .padding(.horizontal, 24)
    }
}
