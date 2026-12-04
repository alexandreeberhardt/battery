import Foundation
import UserNotifications

// Sends one notification when a device drops to the chosen level, and again only after it has charged above it.
@MainActor
final class LowBatteryNotifier {
    static let shared = LowBatteryNotifier()

    private var warned: Set<String> = []

    private var center: UNUserNotificationCenter? {
        // Notifications need an app bundle, which `swift run` does not have.
        Bundle.main.bundleIdentifier == nil ? nil : UNUserNotificationCenter.current()
    }

    // Returns whether macOS lets the app send notifications. It asks the user only the first time.
    func requestPermission() async -> Bool {
        guard let center else { return false }
        return (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func check(_ devices: [Device]) {
        let threshold = UserDefaults.standard.integer(forKey: PrefKey.lowBatteryAlert)
        guard threshold > 0 else {
            warned = []
            return
        }
        for device in devices {
            for battery in device.batteries where battery.part != .chargingCase {
                let key = device.id + "/" + battery.part.rawValue
                if battery.level > threshold {
                    warned.remove(key)
                } else if warned.insert(key).inserted {
                    send(device: device, battery: battery)
                }
            }
        }
    }

    private func send(device: Device, battery: Battery) {
        let name = battery.part == .main ? device.name : "\(device.name) (\(battery.part.title))"
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Low battery")
        content.body = String(localized: "\(name) is at \(formattedPercent(battery.level)).")
        let request = UNNotificationRequest(identifier: device.id + battery.part.rawValue, content: content, trigger: nil)
        center?.add(request)
    }
}
