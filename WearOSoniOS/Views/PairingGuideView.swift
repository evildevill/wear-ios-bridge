import SwiftUI

struct PairingGuideView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Header
                    VStack(spacing: 16) {
                        Image(systemName: "bell.badge.circle.fill")
                            .font(.system(size: 64))
                            .foregroundStyle(.blue.gradient)

                        Text("Connect Your Watch")
                            .font(.title2.bold())
                            .multilineTextAlignment(.center)

                        Text("The app bridge and Apple's notification sharing are two separate connections. Complete them in this order.")
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                    
                    Divider()
                    
                    // Steps
                    VStack(alignment: .leading, spacing: 20) {
                        InstructionStep(
                            number: 1,
                            text: "Complete the watch's factory setup. Most current Wear OS watches require Android for this one-time step.",
                            icon: "checkmark.circle"
                        )

                        InstructionStep(
                            number: 2,
                            text: "Install and open iPhone Bridge on the watch, then allow its Bluetooth and sensor permissions.",
                            icon: "applewatch"
                        )
                        
                        InstructionStep(
                            number: 3,
                            text: "Keep this iPhone app open for the first connection. On the watch, tap Reconnect and wait for Connected securely.",
                            icon: "iphone"
                        )

                        InstructionStep(
                            number: 4,
                            text: "Open iOS Settings and tap Bluetooth.",
                            icon: "gear"
                        )

                        InstructionStep(
                            number: 5,
                            text: "Find your watch in the list and tap the info button next to it.",
                            icon: "info.circle"
                        )

                        InstructionStep(
                            number: 6,
                            text: "Toggle 'Share System Notifications' to ON.",
                            imageName: "SettingUpServices"
                        )
                        
                        InstructionStep(
                            number: 7,
                            text: "If the option is missing, confirm the watch appears under My Devices and reconnect the watch app before trying again.",
                            icon: "exclamationmark.triangle",
                            isWarning: true
                        )
                    }
                    
                    Spacer()
                    
                    Button(action: { dismiss() }) {
                        Text("Done")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .cornerRadius(14)
                    }
                    .padding(.top, 20)
                }
                .padding(24)
            }
            .navigationTitle("Setup Guide")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

struct InstructionStep: View {
    let number: Int
    let text: String
    var icon: String? = nil
    var imageName: String? = nil
    var isWarning: Bool = false
    
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // Number Badge
            Text("\(number)")
                .font(.caption.bold())
                .foregroundColor(.white)
                .frame(width: 24, height: 24)
                .background(isWarning ? Color.orange : Color.blue)
                .clipShape(Circle())
                .padding(.top, 2)
            
            VStack(alignment: .leading, spacing: 8) {
                Text(text)
                    .font(.body)
                    .foregroundColor(isWarning ? .orange : .primary)
                
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.title2)
                        .foregroundColor(.secondary)
                        .frame(height: 40)
                }
                
                if let imageName = imageName {
                    if UIImage(named: imageName) != nil {
                        Image(imageName)
                            .resizable()
                            .scaledToFit()
                            .frame(height: 120)
                            .cornerRadius(8)
                            .shadow(radius: 2)
                    } else {
                        // Recreate the relevant Settings row when no guide screenshot is bundled.
                        HStack {
                            Text("Share System Notifications")
                            Spacer()
                            Toggle("", isOn: .constant(true))
                                .labelsHidden()
                        }
                        .padding()
                        .background(Color(UIColor.secondarySystemBackground))
                        .cornerRadius(8)
                    }
                }
            }
        }
    }
}

#Preview {
    PairingGuideView()
}
