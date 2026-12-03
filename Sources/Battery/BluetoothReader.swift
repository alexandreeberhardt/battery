import Foundation

// Reads the connected Bluetooth devices from system_profiler, which knows the AirPods levels
// (left, right, case) as well as the level of mice and keyboards.
enum BluetoothReader {
    static func read() -> [Device] {
        guard let data = runSystemProfiler() else { return [] }
        return parse(data)
    }

    static func parse(_ data: Data) -> [Device] {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let controllers = root["SPBluetoothDataType"] as? [[String: Any]] else { return [] }
        let entries = controllers.flatMap { $0["device_connected"] as? [[String: Any]] ?? [] }
        return entries.flatMap { entry in
            entry.compactMap { name, info in device(named: name, info: info as? [String: Any] ?? [:]) }
        }
    }

    private static let batteryKeys: [(String, BatteryPart)] = [
        ("device_batteryLevelMain", .main),
        ("device_batteryLevelLeft", .left),
        ("device_batteryLevelRight", .right),
        ("device_batteryLevelCase", .chargingCase),
    ]

    private static func device(named name: String, info: [String: Any]) -> Device? {
        let batteries = batteryKeys.compactMap { key, part in
            percent(info[key]).map { Battery(part: part, level: $0) }
        }
        guard !batteries.isEmpty else { return nil }
        let address = (info["device_address"] as? String).map(Device.normalizedAddress)
        let kind = DeviceKind.guess(
            name: name,
            minorType: info["device_minorType"] as? String,
            productID: info["device_productID"] as? String
        )
        return Device(id: address ?? name, name: name, kind: kind, batteries: batteries)
    }

    // Levels come as "85%"; a plain number is accepted too.
    private static func percent(_ value: Any?) -> Int? {
        let level: Int?
        switch value {
        case let number as NSNumber: level = number.intValue
        case let text as String: level = Int(text.trimmingCharacters(in: CharacterSet(charactersIn: "% ")))
        default: level = nil
        }
        return level.map { min(max($0, 0), 100) }
    }

    private static func runSystemProfiler() -> Data? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/system_profiler")
        process.arguments = ["SPBluetoothDataType", "-json"]
        let output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            return nil
        }
        // A stuck Bluetooth stack must not hold the refresh forever.
        DispatchQueue.global().asyncAfter(deadline: .now() + 10) {
            if process.isRunning { process.terminate() }
        }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return process.terminationStatus == 0 ? data : nil
    }
}
