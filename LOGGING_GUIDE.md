# iPhone Bridge Logging Guide

## Overview

The app now includes comprehensive logging using Apple's native **OSLog** framework. This provides structured, categorized logging that's visible in Xcode Console and can be filtered by category, log level, and subsystem.

---

## 📋 Log Categories

The app logs events across **12 categories**:

| Category | Emoji | Description |
|----------|-------|-------------|
| **Bluetooth** | 📡 | Device scanning, connection, pairing, RSSI |
| **ANCS** | 🔔 | Notification system, ANCS setup, icon requests |
| **Health** | ❤️ | Health data sync, HealthKit operations |
| **Contacts** | 👥 | Contact synchronization |
| **Calls** | 📞 | Phone call handling, CallKit events |
| **Media** | 🎵 | Media playback control |
| **AppIcon** | 🖼️ | App icon fetching and caching |
| **Data** | 💾 | SwiftData persistence operations |
| **Background** | ⏰ | Background tasks, BGTaskScheduler |
| **Encryption** | 🔐 | Encryption/decryption operations |
| **UI** | 🎨 | User interface events |
| **General** | 📋 | General app operations |

---

## 🎯 Log Levels

Each log message has a severity level:

| Level | Emoji | Usage | Example |
|-------|-------|-------|---------|
| **Debug** | 🔍 | Verbose details for development | `Serialized message to JSON (245 bytes)` |
| **Info** | ℹ️ | Standard operational messages | `Found 3 devices during scan` |
| **Event** | 🔔 | Significant state changes | `Bluetooth state changed: Powered On` |
| **Success** | ✅ | Successful operations | `Discovered device: 'Galaxy Watch 6'` |
| **Warning** | ⚠️ | Potential issues | `Bluetooth not powered on` |
| **Error** | ❌ | Failures and exceptions | `Failed to connect: timeout` |

---

## 🛠️ Setup Instructions

### Step 1: Add AppLogger to Xcode Project

1. Open `WearOSoniOS.xcodeproj` in Xcode
2. Right-click on the **"Managers"** group (or create a **"Utilities"** group)
3. Select **"Add Files to WearOSoniOS..."**
4. Navigate to `/WearOSoniOS/Utilities/` and select:
   - `AppLogger.swift`
5. Ensure **"Copy items if needed"** is **unchecked** (file already in place)
6. Ensure **"WearOSoniOS"** target is selected
7. Click **"Add"**

### Step 2: Build the Project

1. Build the project (**⌘ + B**)
2. Fix any import errors if needed
3. Run on simulator (**⌘ + R**)

---

## 📺 Viewing Logs in Xcode

### Console Window

1. Run the app in Xcode (**⌘ + R**)
2. Open the **Debug Area** (bottom panel): **View → Debug Area → Show Debug Area** or **⌘ + Shift + Y**
3. Click the **Console** tab (right side of debug area)
4. You'll see all log messages in real-time!

### Log Format

Each log message includes:
```
[Emoji] [Category Emoji] [File:Line] Function - Message
```

Example:
```
✅ 📡 [BluetoothManager.swift:95] connect(to:) - Initiating connection to 'Galaxy Watch 6' (UUID: 12345678-...)
```

---

## 🔍 Filtering Logs

### By Category (in Xcode Console Filter)

In the **search/filter box** at the bottom of the Console:

```
# Show only Bluetooth logs
Bluetooth

# Show only ANCS logs
ANCS

# Show only errors
❌

# Show only success messages
✅

# Combine filters (Bluetooth + Success)
Bluetooth ✅
```

### By Subsystem (Advanced)

Using the **Console.app** (macOS app):

1. Open **Console.app** (in `/Applications/Utilities/`)
2. Select your device/simulator from the sidebar
3. Click **Start** to begin streaming
4. Filter by subsystem:
   ```
   subsystem:com.wearosios
   ```
5. Filter by category:
   ```
   category:Bluetooth
   ```

---

## 🧪 Testing the Logging System

### Method 1: Use the Test Function

Add this to any view (like `SettingsView.swift`):

```swift
Button("Test Logging") {
    AppLogger.logTestMessages()
}
```

This will log a message for each category and log level.

### Method 2: Trigger Real Events

1. **Bluetooth Logs**:
   - Start scanning for devices
   - Connect to a watch
   - Check console for: `Bluetooth scan STARTED`, `Discovered device`, etc.

2. **ANCS Logs**:
   - Pair the watch, enable Share System Notifications in iPhone Bluetooth settings, and send a real notification to the iPhone.
   - Check for ANCS availability, notification receipt, and action logs.

3. **Health Logs**:
   - Sync health data from watch
   - Check for: `Synced Heart Rate: 72 bpm`

4. **Data Logs**:
   - Connect/disconnect a device
   - Check for: `Data save: Device (count: 1)`

---

## 📊 Common Log Patterns

### Device Connection Flow

```
🔍 📡 [BluetoothManager.swift:64] startScanning() - Cleared 0 devices from cache
🔔 📡 [BluetoothManager.swift:63] startScanning() - Bluetooth scan STARTED
✅ 📡 [BluetoothManager.swift:272] centralManager(_:didDiscover:advertisementData:rssi:) - Discovered device: 'Galaxy Watch 6' | RSSI: -65 dBm | UUID: ...
🔔 📡 [BluetoothManager.swift:94] connect(to:) - Initiating connection to 'Galaxy Watch 6' (UUID: ...)
🔔 📡 [BluetoothManager.swift:286] centralManager(_:didConnect:) - Device 'Galaxy Watch 6' state: CONNECTED
ℹ️ 📡 [BluetoothManager.swift:287] centralManager(_:didConnect:) - Discovering services for 'Galaxy Watch 6'...
✅ 💾 [DataManager.swift:45] saveDevice(_:) - Data save: Device (count: 1)
```

### App Icon Request Flow

```
🔔 🖼️ [ANCSManager.swift:45] handleIconRequest(for:replyHandler:) - Watch requested app icon for: com.whatsapp.WhatsApp
🔍 🖼️ [AppIconService.swift:64] getIcon(for:) - Checking memory cache for com.whatsapp.WhatsApp
🔍 🖼️ [AppIconService.swift:69] getIcon(for:) - Checking disk cache for com.whatsapp.WhatsApp
ℹ️ 🖼️ [AppIconService.swift:90] fetchFromNetwork(bundleId:) - Fetching from iTunes API...
✅ 🖼️ [AppIconService.swift:124] fetchFromNetwork(bundleId:) - Fetched icon for com.whatsapp.WhatsApp
✅ 🖼️ [ANCSManager.swift:53] handleIconRequest(for:replyHandler:) - Sending icon for 'com.whatsapp.WhatsApp' (3542 bytes)
```

### Encryption Flow

```
🔍 📡 [BluetoothManager.swift:172] sendDataToWatch(_:device:) - Serialized message to JSON (245 bytes)
🔍 🔐 [BluetoothManager.swift:178] sendDataToWatch(_:device:) - Encryption encrypt: 256 bytes
✅ 📡 [BluetoothManager.swift:187] sendDataToWatch(_:device:) - Sent 256 bytes to 'Galaxy Watch 6'
```

---

## 🎯 Quick Reference

### In Your Code

```swift
// Import at the top
import OSLog

// Basic logging
AppLogger.debug("Detailed debug info", category: .bluetooth)
AppLogger.info("Standard info", category: .ancs)
AppLogger.warning("Something might be wrong", category: .health)
AppLogger.error("Error occurred", category: .data, error: someError)
AppLogger.success("Operation succeeded", category: .contacts)
AppLogger.event("Important state change", category: .calls)

// Specialized logging
AppLogger.logDeviceConnection(deviceName: "Galaxy Watch", state: "CONNECTED")
AppLogger.logNotification(appName: "WhatsApp", title: "New message", filtered: false)
AppLogger.logHealthSync(type: "Heart Rate", value: 72, unit: "bpm")
AppLogger.logContactSync(count: 250, operation: "incremental sync")
AppLogger.logCallEvent(state: "ringing", phoneNumber: "555-1234")
AppLogger.logMediaPlayback(title: "Song Name", artist: "Artist", state: "playing")
AppLogger.logBackgroundTask(taskId: "com.wearosios.healthsync", status: "started")
AppLogger.logEncryption(operation: "encrypt", dataSize: 256)
```

---

## 🐛 Troubleshooting

### No Logs Appearing

1. **Check Debug Area is visible**: **⌘ + Shift + Y**
2. **Ensure app is running** (not just built)
3. **Check filter isn't hiding logs**: Clear the console search box
4. **Restart Xcode** if console is frozen

### Too Many Logs

**Filter by category**:
- Add category name to console filter: `Bluetooth`
- Or emoji: `📡`

**Reduce debug logs** (in production):
- Comment out `AppLogger.debug()` calls
- Keep only `info`, `warning`, `error`, `success`

### Can't Find Specific Event

**Use Console.app** for advanced filtering:
1. Open Console.app
2. Select your simulator
3. Use predicates:
   ```
   subsystem:com.wearosios AND category:Bluetooth
   subsystem:com.wearosios AND messageType >= error
   ```

---

## 📱 Production Considerations

### Before App Store Submission

1. **Reduce debug logs**: Remove or comment out `AppLogger.debug()` calls
2. **Keep essential logs**: Info, warnings, errors, events are useful for debugging user issues
3. **OSLog is efficient**: Unlike `print()`, OSLog has minimal performance impact
4. **Logs are private**: OSLog redacts sensitive data automatically in production builds

### Privacy

OSLog automatically marks dynamic strings as private in release builds. To explicitly mark data:

```swift
// Automatically private in release
AppLogger.info("User email: \(userEmail)", category: .general)

// Force public (use carefully!)
AppLogger.info("App version: \(appVersion, privacy: .public)", category: .general)
```

---

## 🎉 Benefits of This Logging System

1. **Structured & Categorized**: Easy to filter and search
2. **Native iOS**: Uses OSLog for optimal performance
3. **Emoji Visual Aids**: Quick visual scanning in console
4. **File/Line Info**: Jump directly to source code
5. **Zero Config**: Works out of the box in Xcode
6. **Production Ready**: Efficient and privacy-conscious

---

**Happy Logging! 🚀**

*Last Updated: November 23, 2025*
