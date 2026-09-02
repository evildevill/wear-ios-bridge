import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var bluetoothManager = BluetoothManager.shared
    @StateObject private var themeManager = ThemeManager.shared
    @StateObject private var dataManager = DataManager.shared
    @StateObject private var ancsManager = ANCSManager.shared
    @State private var showOnboarding = !UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")

    init() {
        // Configure tab bar appearance
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor.black.withAlphaComponent(0.95)

        // Tab item colors
        appearance.stackedLayoutAppearance.normal.iconColor = .gray
        appearance.stackedLayoutAppearance.normal.titleTextAttributes = [.foregroundColor: UIColor.gray]
        appearance.stackedLayoutAppearance.selected.iconColor = UIColor(red: 0, green: 0.78, blue: 1, alpha: 1)
        appearance.stackedLayoutAppearance.selected.titleTextAttributes = [.foregroundColor: UIColor(red: 0, green: 0.78, blue: 1, alpha: 1)]

        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }

    var body: some View {
        TabView {
            // Home Tab
            NavigationView {
                ZStack {
                    GlassTheme.backgroundGradient(isDark: themeManager.isDarkMode)
                        .ignoresSafeArea()
                        .animation(.easeInOut(duration: 0.5), value: themeManager.isDarkMode)

                    VStack {
                        if bluetoothManager.hasActiveConnection {
                            DeviceDetailView()
                        } else {
                            DeviceListView()
                        }
                    }
                }
                .navigationTitle("")
                .navigationBarHidden(true)
            }
            .tabItem {
                Label("Home", systemImage: "house.fill")
            }

            // Notifications Tab
            NavigationView {
                ZStack {
                    GlassTheme.backgroundGradient(isDark: themeManager.isDarkMode)
                        .ignoresSafeArea()

                    NotificationHistoryView()
                }
                .navigationTitle("")
                .navigationBarHidden(true)
            }
            .tabItem {
                Label("Notifications", systemImage: "bell.fill")
            }

            // Settings Tab
            NavigationView {
                ZStack {
                    GlassTheme.backgroundGradient(isDark: themeManager.isDarkMode)
                        .ignoresSafeArea()

                    SettingsView()
                }
                .navigationTitle("")
                .navigationBarHidden(true)
            }
            .tabItem {
                Label("Settings", systemImage: "gearshape.fill")
            }
        }
        .accentColor(Color(hex: "00C6FF"))
        .environmentObject(bluetoothManager)
        .environmentObject(themeManager)
        .environmentObject(ancsManager)
        .fullScreenCover(isPresented: $showOnboarding) {
            OnboardingView()
                .environmentObject(themeManager)
        }
        .onAppear {
            // Configure DataManager with model context
            dataManager.configure(modelContext: modelContext)

            // Load persisted devices
            let persistedDevices = dataManager.loadDevices()
            ContactsManager.shared.refreshStatistics()
            print("📦 Loaded \(persistedDevices.count) persisted devices")
            dataManager.markAllDevicesDisconnected(except: bluetoothManager.activeDeviceID)
            bluetoothManager.persistCurrentSession()

            // Log app startup
            AppLogger.success("App launched successfully", category: .general)
            AppLogger.info("Loaded \(persistedDevices.count) persisted devices", category: .data)

        }
    }
}

#Preview {
    ContentView()
}
