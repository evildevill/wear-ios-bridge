import Foundation
import CoreBluetooth

enum DeviceConnectionState {
    case disconnected
    case connecting
    case connected
    case disconnecting
}

class WearOSDevice: Identifiable, ObservableObject {
    let id: UUID
    let peripheral: CBPeripheral
    @Published var name: String
    @Published var rssi: Int
    @Published var connectionState: DeviceConnectionState
    @Published var batteryLevel: Int?
    @Published var lastSeen: Date

    init(peripheral: CBPeripheral, rssi: Int) {
        self.id = peripheral.identifier
        self.peripheral = peripheral
        self.name = peripheral.name ?? "Unknown Device"
        self.rssi = rssi
        self.connectionState = .disconnected
        self.lastSeen = Date()
    }

    var signalStrength: String {
        switch rssi {
        case let x where x >= -50:
            return "Excellent"
        case let x where x >= -70:
            return "Good"
        case let x where x >= -85:
            return "Fair"
        default:
            return "Weak"
        }
    }

    var signalBars: Int {
        switch rssi {
        case let x where x >= -50:
            return 4
        case let x where x >= -70:
            return 3
        case let x where x >= -85:
            return 2
        default:
            return 1
        }
    }

    func updateRSSI(_ newRSSI: Int) {
        self.rssi = newRSSI
        self.lastSeen = Date()
    }
}
