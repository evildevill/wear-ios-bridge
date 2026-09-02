import Foundation
import SwiftData
import CoreBluetooth

@MainActor
class DataManager: ObservableObject {
    static let shared = DataManager()

    private var modelContext: ModelContext?

    private init() {}

    func configure(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - Device Operations

    func saveDevice(_ device: WearOSDevice) {
        guard let context = modelContext else { return }

        // Check if device already exists
        let peripheralId = device.peripheral.identifier.uuidString
        let descriptor = FetchDescriptor<PersistentDevice>(
            predicate: #Predicate { $0.peripheralIdentifier == peripheralId }
        )

        do {
            let existing = try context.fetch(descriptor)

            if let existingDevice = existing.first {
                // Update existing device
                existingDevice.name = device.name
                existingDevice.batteryLevel = device.batteryLevel ?? 0
                existingDevice.isConnected = device.connectionState == .connected
                existingDevice.lastModifiedDate = Date()

                if device.connectionState == .connected {
                    existingDevice.lastConnectedDate = Date()
                } else {
                    existingDevice.lastDisconnectedDate = Date()
                }
            } else {
                // Create new device
                let persistentDevice = PersistentDevice(from: device)
                context.insert(persistentDevice)
            }

            try context.save()
        } catch {
            print("❌ Error saving device: \(error)")
        }
    }

    func saveBridgeDevice(
        id: UUID,
        name: String,
        modelName: String?,
        manufacturer: String?,
        firmwareVersion: String?,
        batteryLevel: Int,
        isConnected: Bool
    ) {
        guard let context = modelContext else { return }

        let descriptor = FetchDescriptor<PersistentDevice>(
            predicate: #Predicate { $0.id == id }
        )

        do {
            if let device = try context.fetch(descriptor).first {
                device.name = name
                device.modelName = modelName
                device.manufacturer = manufacturer
                device.firmwareVersion = firmwareVersion
                device.batteryLevel = batteryLevel
                device.isConnected = isConnected
                device.isPaired = true
                device.encryptionEnabled = true
                device.lastModifiedDate = Date()
                if isConnected {
                    device.lastConnectedDate = Date()
                } else {
                    device.lastDisconnectedDate = Date()
                }
            } else {
                let device = PersistentDevice(
                    id: id,
                    peripheralIdentifier: "bridge:\(id.uuidString)",
                    name: name,
                    modelName: modelName,
                    manufacturer: manufacturer,
                    batteryLevel: batteryLevel,
                    isConnected: isConnected,
                    isPaired: true,
                    encryptionEnabled: true,
                    supportsNotifications: true,
                    supportsHealthData: true,
                    supportsCallHandling: true,
                    supportsMediaControl: false
                )
                device.firmwareVersion = firmwareVersion
                device.lastConnectedDate = isConnected ? Date() : nil
                context.insert(device)
            }

            try context.save()
        } catch {
            print("❌ Error saving bridge device: \(error)")
        }
    }

    func loadDevices() -> [PersistentDevice] {
        guard let context = modelContext else { return [] }

        let descriptor = FetchDescriptor<PersistentDevice>(
            sortBy: [SortDescriptor(\.lastModifiedDate, order: .reverse)]
        )

        do {
            return try context.fetch(descriptor)
        } catch {
            print("❌ Error loading devices: \(error)")
            return []
        }
    }

    func deleteDevice(_ device: PersistentDevice) {
        guard let context = modelContext else { return }

        context.delete(device)

        do {
            try context.save()
        } catch {
            print("❌ Error deleting device: \(error)")
        }
    }

    func updateDeviceConnection(peripheralId: String, isConnected: Bool) {
        guard let context = modelContext else { return }

        let descriptor = FetchDescriptor<PersistentDevice>(
            predicate: #Predicate { $0.peripheralIdentifier == peripheralId }
        )

        do {
            let devices = try context.fetch(descriptor)
            if let device = devices.first {
                device.isConnected = isConnected
                device.lastModifiedDate = Date()

                if isConnected {
                    device.lastConnectedDate = Date()
                } else {
                    device.lastDisconnectedDate = Date()
                }

                try context.save()
            }
        } catch {
            print("❌ Error updating device connection: \(error)")
        }
    }

    func updateBridgeDeviceConnection(id: UUID, isConnected: Bool) {
        guard let context = modelContext else { return }

        let descriptor = FetchDescriptor<PersistentDevice>(
            predicate: #Predicate { $0.id == id }
        )

        do {
            if let device = try context.fetch(descriptor).first {
                device.isConnected = isConnected
                device.lastModifiedDate = Date()
                if isConnected {
                    device.lastConnectedDate = Date()
                } else {
                    device.lastDisconnectedDate = Date()
                }
                try context.save()
            }
        } catch {
            print("❌ Error updating bridge connection: \(error)")
        }
    }

    func markAllDevicesDisconnected(except activeID: UUID? = nil) {
        guard let context = modelContext else { return }

        do {
            for device in try context.fetch(FetchDescriptor<PersistentDevice>()) where device.id != activeID {
                device.isConnected = false
            }
            try context.save()
        } catch {
            print("❌ Error clearing stale device connections: \(error)")
        }
    }

    // MARK: - Notification Operations

    @discardableResult
    func saveNotification(_ notification: PersistentNotification) -> Bool {
        guard let context = modelContext else { return false }

        do {
            if let sourceIdentifier = notification.sourceIdentifier {
                let deviceID = notification.deviceId
                let descriptor = FetchDescriptor<PersistentNotification>(
                    predicate: #Predicate {
                        $0.deviceId == deviceID && $0.sourceIdentifier == sourceIdentifier
                    }
                )
                if let existing = try context.fetch(descriptor).first {
                    existing.appBundleId = notification.appBundleId
                    existing.appName = notification.appName
                    existing.title = notification.title
                    existing.message = notification.message
                    existing.timestamp = notification.timestamp
                    existing.category = notification.category
                    existing.wasDelivered = notification.wasDelivered
                    existing.wasDismissed = false
                    try context.save()
                    return false
                }
            }

            context.insert(notification)
            try context.save()
            return true
        } catch {
            print("❌ Error saving notification: \(error)")
            return false
        }
    }

    func markNotificationDismissed(deviceID: UUID, sourceIdentifier: String) {
        guard let context = modelContext else { return }
        let descriptor = FetchDescriptor<PersistentNotification>(
            predicate: #Predicate {
                $0.deviceId == deviceID && $0.sourceIdentifier == sourceIdentifier
            }
        )
        do {
            if let notification = try context.fetch(descriptor).first {
                notification.wasDismissed = true
                try context.save()
            }
        } catch {
            print("❌ Error updating notification removal: \(error)")
        }
    }

    func getNotifications(for deviceId: UUID, limit: Int = 50) -> [PersistentNotification] {
        guard let context = modelContext else { return [] }

        let descriptor = FetchDescriptor<PersistentNotification>(
            predicate: #Predicate { $0.deviceId == deviceId },
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )

        do {
            let notifications = try context.fetch(descriptor)
            return Array(notifications.prefix(limit))
        } catch {
            print("❌ Error fetching notifications: \(error)")
            return []
        }
    }

    func markNotificationAsDelivered(_ notificationId: UUID) {
        guard let context = modelContext else { return }

        let descriptor = FetchDescriptor<PersistentNotification>(
            predicate: #Predicate { $0.id == notificationId }
        )

        do {
            let notifications = try context.fetch(descriptor)
            if let notification = notifications.first {
                notification.wasDelivered = true
                try context.save()
            }
        } catch {
            print("❌ Error marking notification as delivered: \(error)")
        }
    }

    // MARK: - Health Data Operations

    func saveHealthData(_ healthData: PersistentHealthData) {
        guard let context = modelContext else { return }

        context.insert(healthData)

        do {
            try context.save()
        } catch {
            print("❌ Error saving health data: \(error)")
        }
    }

    func getHealthData(for deviceId: UUID, dataType: String? = nil, limit: Int = 100) -> [PersistentHealthData] {
        guard let context = modelContext else { return [] }

        var descriptor: FetchDescriptor<PersistentHealthData>

        if let dataType = dataType {
            descriptor = FetchDescriptor<PersistentHealthData>(
                predicate: #Predicate { $0.deviceId == deviceId && $0.dataType == dataType },
                sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
            )
        } else {
            descriptor = FetchDescriptor<PersistentHealthData>(
                predicate: #Predicate { $0.deviceId == deviceId },
                sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
            )
        }

        do {
            let data = try context.fetch(descriptor)
            return Array(data.prefix(limit))
        } catch {
            print("❌ Error fetching health data: \(error)")
            return []
        }
    }

    func markHealthDataAsSynced(_ healthDataId: UUID) {
        guard let context = modelContext else { return }

        let descriptor = FetchDescriptor<PersistentHealthData>(
            predicate: #Predicate { $0.id == healthDataId }
        )

        do {
            let dataArray = try context.fetch(descriptor)
            if let data = dataArray.first {
                data.syncedToHealthKit = true
                try context.save()
            }
        } catch {
            print("❌ Error marking health data as synced: \(error)")
        }
    }

    // MARK: - Statistics

    func getDeviceStatistics(for deviceId: UUID) -> (notifications: Int, healthData: Int, connectionTime: TimeInterval) {
        guard let context = modelContext else { return (0, 0, 0) }

        // Get device
        let deviceDescriptor = FetchDescriptor<PersistentDevice>(
            predicate: #Predicate { $0.id == deviceId }
        )

        do {
            let devices = try context.fetch(deviceDescriptor)
            if let device = devices.first {
                return (
                    notifications: device.totalNotificationsSent,
                    healthData: device.totalHealthDataSynced,
                    connectionTime: device.totalConnectionTime
                )
            }
        } catch {
            print("❌ Error fetching statistics: \(error)")
        }

        return (0, 0, 0)
    }

    func incrementNotificationCount(for deviceId: UUID) {
        guard let context = modelContext else { return }

        let descriptor = FetchDescriptor<PersistentDevice>(
            predicate: #Predicate { $0.id == deviceId }
        )

        do {
            let devices = try context.fetch(descriptor)
            if let device = devices.first {
                device.totalNotificationsSent += 1
                try context.save()
            }
        } catch {
            print("❌ Error incrementing notification count: \(error)")
        }
    }

    func incrementHealthDataCount(for deviceId: UUID) {
        guard let context = modelContext else { return }

        let descriptor = FetchDescriptor<PersistentDevice>(
            predicate: #Predicate { $0.id == deviceId }
        )

        do {
            let devices = try context.fetch(descriptor)
            if let device = devices.first {
                device.totalHealthDataSynced += 1
                try context.save()
            }
        } catch {
            print("❌ Error incrementing health data count: \(error)")
        }
    }

    // MARK: - Contact Operations

    func saveContact(_ contact: PersistentContact) {
        guard let context = modelContext else { return }

        // Check if contact already exists
        let identifier = contact.identifier
        let descriptor = FetchDescriptor<PersistentContact>(
            predicate: #Predicate { $0.identifier == identifier }
        )

        do {
            let existing = try context.fetch(descriptor)

            if let existingContact = existing.first {
                // Update existing contact
                existingContact.givenName = contact.givenName
                existingContact.familyName = contact.familyName
                existingContact.middleName = contact.middleName
                existingContact.nickname = contact.nickname
                existingContact.phoneNumbers = contact.phoneNumbers
                existingContact.emailAddresses = contact.emailAddresses
                existingContact.photoData = contact.photoData
                existingContact.hasPhoto = contact.photoData != nil
                existingContact.organizationName = contact.organizationName
                existingContact.jobTitle = contact.jobTitle
                existingContact.lastModifiedDate = Date()
                existingContact.wasSyncedToWatch = false
            } else {
                // Create new contact
                context.insert(contact)
            }

            try context.save()
        } catch {
            print("❌ Error saving contact: \(error)")
        }
    }

    func updateContact(_ contact: PersistentContact) {
        guard let context = modelContext else { return }

        let identifier = contact.identifier
        let descriptor = FetchDescriptor<PersistentContact>(
            predicate: #Predicate { $0.identifier == identifier }
        )

        do {
            let existing = try context.fetch(descriptor)

            if let existingContact = existing.first {
                existingContact.givenName = contact.givenName
                existingContact.familyName = contact.familyName
                existingContact.middleName = contact.middleName
                existingContact.nickname = contact.nickname
                existingContact.phoneNumbers = contact.phoneNumbers
                existingContact.emailAddresses = contact.emailAddresses
                existingContact.photoData = contact.photoData
                existingContact.hasPhoto = contact.photoData != nil
                existingContact.organizationName = contact.organizationName
                existingContact.jobTitle = contact.jobTitle
                existingContact.lastModifiedDate = Date()
                existingContact.wasSyncedToWatch = false

                try context.save()
            }
        } catch {
            print("❌ Error updating contact: \(error)")
        }
    }

    func deleteContact(identifier: String) {
        guard let context = modelContext else { return }

        let descriptor = FetchDescriptor<PersistentContact>(
            predicate: #Predicate { $0.identifier == identifier }
        )

        do {
            let contacts = try context.fetch(descriptor)
            if let contact = contacts.first {
                context.delete(contact)
                try context.save()
            }
        } catch {
            print("❌ Error deleting contact: \(error)")
        }
    }

    func getAllContacts() -> [PersistentContact] {
        guard let context = modelContext else { return [] }

        let descriptor = FetchDescriptor<PersistentContact>(
            sortBy: [SortDescriptor(\.givenName), SortDescriptor(\.familyName)]
        )

        do {
            return try context.fetch(descriptor)
        } catch {
            print("❌ Error fetching contacts: \(error)")
            return []
        }
    }

    func getContact(identifier: String) -> PersistentContact? {
        guard let context = modelContext else { return nil }

        let descriptor = FetchDescriptor<PersistentContact>(
            predicate: #Predicate { $0.identifier == identifier }
        )

        do {
            let contacts = try context.fetch(descriptor)
            return contacts.first
        } catch {
            print("❌ Error fetching contact: \(error)")
            return nil
        }
    }

    func markContactAsSynced(identifier: String) {
        guard let context = modelContext else { return }

        let descriptor = FetchDescriptor<PersistentContact>(
            predicate: #Predicate { $0.identifier == identifier }
        )

        do {
            let contacts = try context.fetch(descriptor)
            if let contact = contacts.first {
                contact.wasSyncedToWatch = true
                contact.lastSyncDate = Date()
                try context.save()
            }
        } catch {
            print("❌ Error marking contact as synced: \(error)")
        }
    }

    func getContactCount() -> Int {
        guard let context = modelContext else { return 0 }

        let descriptor = FetchDescriptor<PersistentContact>()

        do {
            let contacts = try context.fetch(descriptor)
            return contacts.count
        } catch {
            print("❌ Error fetching contact count: \(error)")
            return 0
        }
    }

    // MARK: - Call Operations

    func saveCall(_ call: PersistentCall) {
        guard let context = modelContext else { return }

        // Check if call already exists
        let callId = call.id
        let descriptor = FetchDescriptor<PersistentCall>(
            predicate: #Predicate { $0.id == callId }
        )

        do {
            let existing = try context.fetch(descriptor)

            if existing.isEmpty {
                // Create new call
                context.insert(call)
            }

            try context.save()
        } catch {
            print("❌ Error saving call: \(error)")
        }
    }

    func updateCall(_ call: PersistentCall) {
        guard let context = modelContext else { return }

        let callId = call.id
        let descriptor = FetchDescriptor<PersistentCall>(
            predicate: #Predicate { $0.id == callId }
        )

        do {
            let existing = try context.fetch(descriptor)

            if let existingCall = existing.first {
                existingCall.state = call.state
                existingCall.endTime = call.endTime
                existingCall.duration = call.duration
                existingCall.wasSentToWatch = call.wasSentToWatch
                existingCall.wasAnsweredFromWatch = call.wasAnsweredFromWatch
                existingCall.wasDeclinedFromWatch = call.wasDeclinedFromWatch

                try context.save()
            }
        } catch {
            print("❌ Error updating call: \(error)")
        }
    }

    func getAllCalls(limit: Int = 100) -> [PersistentCall] {
        guard let context = modelContext else { return [] }

        let descriptor = FetchDescriptor<PersistentCall>(
            sortBy: [SortDescriptor(\.startTime, order: .reverse)]
        )

        do {
            let calls = try context.fetch(descriptor)
            return Array(calls.prefix(limit))
        } catch {
            print("❌ Error fetching calls: \(error)")
            return []
        }
    }

    func getCall(id: UUID) -> PersistentCall? {
        guard let context = modelContext else { return nil }

        let descriptor = FetchDescriptor<PersistentCall>(
            predicate: #Predicate { $0.id == id }
        )

        do {
            let calls = try context.fetch(descriptor)
            return calls.first
        } catch {
            print("❌ Error fetching call: \(error)")
            return nil
        }
    }

    func getCallCount() -> Int {
        guard let context = modelContext else { return 0 }

        let descriptor = FetchDescriptor<PersistentCall>()

        do {
            let calls = try context.fetch(descriptor)
            return calls.count
        } catch {
            print("❌ Error fetching call count: \(error)")
            return 0
        }
    }

    func deleteOldCalls(olderThan days: Int = 30) {
        guard let context = modelContext else { return }

        let cutoffDate = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        let descriptor = FetchDescriptor<PersistentCall>(
            predicate: #Predicate { $0.startTime < cutoffDate }
        )

        do {
            let oldCalls = try context.fetch(descriptor)
            for call in oldCalls {
                context.delete(call)
            }
            try context.save()
            print("🗑️ Deleted \(oldCalls.count) old calls")
        } catch {
            print("❌ Error deleting old calls: \(error)")
        }
    }
}
