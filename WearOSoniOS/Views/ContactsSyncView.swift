import SwiftUI

struct ContactsSyncView: View {
    @StateObject private var contactsManager = ContactsManager.shared
    @StateObject private var themeManager = ThemeManager.shared

    @State private var showingPermissionAlert = false
    @State private var showingErrorAlert = false

    var body: some View {
        ZStack {
            GlassTheme.backgroundGradient(isDark: themeManager.isDarkMode).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    headerSection

                    // Permission Status
                    permissionSection

                    // Sync Status
                    if contactsManager.contactPermissionGranted {
                        syncStatusSection
                    }

                    // Sync Actions
                    if contactsManager.contactPermissionGranted {
                        syncActionsSection
                    }

                    // Statistics
                    if contactsManager.contactPermissionGranted {
                        statisticsSection
                    }

                    Spacer(minLength: 40)
                }
                .padding()
            }
        }
        .alert("Permission Required", isPresented: $showingPermissionAlert) {
            Button("Open Settings", action: {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            })
            Button("Cancel", role: .cancel, action: {})
        } message: {
            Text("Please grant Contacts permission in Settings to sync your contacts to your WearOS device.")
        }
        .alert("Sync Error", isPresented: $showingErrorAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(contactsManager.syncError ?? "An unknown error occurred during contact sync.")
        }
        .onChange(of: contactsManager.syncError) { oldValue, newValue in
            if newValue != nil {
                showingErrorAlert = true
            }
        }
        .onAppear {
            contactsManager.refreshStatistics()
        }
    }

    // MARK: - Header Section

    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "person.2.crop.square.stack.fill")
                .font(.system(size: 60))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.blue, .cyan],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Text("Contact Sync")
                .font(.title.bold())
                .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))

            Text("Sync your iPhone contacts to your WearOS watch")
                .font(.subheadline)
                .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                .multilineTextAlignment(.center)
        }
        .padding(.top, 20)
    }

    // MARK: - Permission Section

    private var permissionSection: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: contactsManager.contactPermissionGranted ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                    .foregroundColor(contactsManager.contactPermissionGranted ? .green : .orange)
                    .font(.title2)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Contacts Permission")
                        .font(.headline)
                        .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))

                    Text(contactsManager.contactPermissionGranted ? "Granted" : "Not Granted")
                        .font(.subheadline)
                        .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                }

                Spacer()

                if !contactsManager.contactPermissionGranted {
                    Button(action: {
                        Task {
                            do {
                                try await contactsManager.requestPermission()
                            } catch {
                                showingPermissionAlert = true
                            }
                        }
                    }) {
                        Text("Grant")
                            .font(.subheadline.bold())
                            .foregroundColor(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 8)
                            .background(Color.blue)
                            .cornerRadius(8)
                    }
                }
            }
            .padding()
            .background(.ultraThinMaterial)
            .cornerRadius(12)
        }
    }

    // MARK: - Sync Status Section

    private var syncStatusSection: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Sync Status")
                        .font(.headline)
                        .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))

                    if contactsManager.isSyncing {
                        Text("Syncing...")
                            .font(.subheadline)
                            .foregroundColor(.blue)
                    } else if let lastSync = contactsManager.lastSyncDate {
                        Text("Last synced: \(formatDate(lastSync))")
                            .font(.subheadline)
                            .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                    } else {
                        Text("Never synced")
                            .font(.subheadline)
                            .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                    }
                }

                Spacer()

                if contactsManager.isSyncing {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle())
                }
            }
            .padding()
            .background(.ultraThinMaterial)
            .cornerRadius(12)

            // Progress Bar
            if contactsManager.isSyncing {
                VStack(spacing: 8) {
                    ProgressView(value: contactsManager.syncProgress)
                        .progressViewStyle(LinearProgressViewStyle())
                        .tint(.blue)

                    HStack {
                        Text("\(contactsManager.syncedContacts) / \(contactsManager.totalContacts)")
                            .font(.caption)
                            .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))

                        Spacer()

                        Text("\(Int(contactsManager.syncProgress * 100))%")
                            .font(.caption.bold())
                            .foregroundColor(.blue)
                    }
                }
                .padding()
                .background(.ultraThinMaterial)
                .cornerRadius(12)
            }
        }
    }

    // MARK: - Sync Actions Section

    private var syncActionsSection: some View {
        VStack(spacing: 12) {
            Button(action: {
                Task {
                    do {
                        try await contactsManager.performFullSync()
                    } catch {
                        print("❌ Full sync failed: \(error)")
                    }
                }
            }) {
                HStack {
                    Image(systemName: "arrow.clockwise.circle.fill")
                        .font(.title2)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Full Sync")
                            .font(.headline)

                        Text("Sync all contacts to your watch")
                            .font(.caption)
                            .opacity(0.7)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .opacity(0.5)
                }
                .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
                .padding()
                .background(.ultraThinMaterial)
                .cornerRadius(12)
            }
            .disabled(contactsManager.isSyncing)

            Button(action: {
                Task {
                    do {
                        try await contactsManager.performIncrementalSync()
                    } catch {
                        print("❌ Incremental sync failed: \(error)")
                    }
                }
            }) {
                HStack {
                    Image(systemName: "arrow.triangle.2.circlepath.circle.fill")
                        .font(.title2)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Incremental Sync")
                            .font(.headline)

                        Text("Sync only new and updated contacts")
                            .font(.caption)
                            .opacity(0.7)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .opacity(0.5)
                }
                .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
                .padding()
                .background(.ultraThinMaterial)
                .cornerRadius(12)
            }
            .disabled(contactsManager.isSyncing)
        }
    }

    // MARK: - Statistics Section

    private var statisticsSection: some View {
        VStack(spacing: 16) {
            Text("Statistics")
                .font(.headline)
                .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 12) {
                statCard(
                    title: "Total",
                    value: "\(contactsManager.totalContacts)",
                    icon: "person.2.fill",
                    color: .blue
                )

                statCard(
                    title: "Synced",
                    value: "\(contactsManager.syncedContacts)",
                    icon: "checkmark.circle.fill",
                    color: .green
                )
            }

            if let lastSync = contactsManager.lastSyncDate {
                HStack {
                    Image(systemName: "clock.fill")
                        .foregroundColor(.purple)

                    Text("Last sync: \(formatDate(lastSync))")
                        .font(.subheadline)
                        .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))

                    Spacer()
                }
                .padding()
                .background(.ultraThinMaterial)
                .cornerRadius(12)
            }
        }
    }

    // MARK: - Helper Views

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

    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

#Preview {
    ContactsSyncView()
}
