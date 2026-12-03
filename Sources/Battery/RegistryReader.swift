import Foundation
import IOKit

// Reads the IORegistry entries that carry a BatteryPercent, like `ioreg -r -k BatteryPercent`.
// Magic Mouse, Keyboard and Trackpad publish their level there, also when plugged in by cable.
enum RegistryReader {
    static func matching() -> CFMutableDictionary {
        let dictionary = IOServiceMatching("IOService") as NSMutableDictionary
        dictionary["IOPropertyExistsMatch"] = "BatteryPercent"
        return dictionary
    }

    static func read() -> [Device] {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, matching(), &iterator) == KERN_SUCCESS else { return [] }
        defer { IOObjectRelease(iterator) }
        var devices: [Device] = []
        while case let service = IOIteratorNext(iterator), service != 0 {
            if let device = device(from: service), !devices.contains(where: { $0.id == device.id }) {
                devices.append(device)
            }
            IOObjectRelease(service)
        }
        return devices
    }

    private static func device(from service: io_object_t) -> Device? {
        guard let level = property(service, "BatteryPercent") as? Int else { return nil }
        let name = property(service, "Product") as? String ?? String(localized: "Bluetooth device")
        let address = (property(service, "DeviceAddress") as? String).map(Device.normalizedAddress)
        let serial = property(service, "SerialNumber") as? String
        return Device(
            id: address ?? serial ?? name,
            name: name,
            kind: DeviceKind.guess(name: name),
            batteries: [Battery(part: .main, level: min(max(level, 0), 100))]
        )
    }

    private static func property(_ service: io_object_t, _ key: String) -> Any? {
        IORegistryEntryCreateCFProperty(service, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
    }
}
