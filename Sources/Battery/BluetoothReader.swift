import Foundation

// Reads the connected Bluetooth devices from system_profiler, which knows the AirPods levels
// (left, right, case) as well as the level of mice and keyboards.
enum BluetoothReader {
    static func read() -> [Device] {
        guard let data = runSystemProfiler() else { return [] }
        return parse(data, remembersCaseLevels: true)
    }

    // Sample data is parsed without remembering, so made-up levels stay out of the preferences.
    static func parse(_ data: Data, remembersCaseLevels: Bool = false) -> [Device] {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let controllers = root["SPBluetoothDataType"] as? [[String: Any]] else { return [] }
        let entries = controllers.flatMap { $0["device_connected"] as? [[String: Any]] ?? [] }
        if remembersCaseLevels {
            rememberCaseLevels(controllers.flatMap { $0["device_not_connected"] as? [[String: Any]] ?? [] })
            rememberCaseLevels(entries)
        }
        return entries.flatMap { entry in
            entry.compactMap { name, info in device(named: name, info: info as? [String: Any] ?? [:]) }
        }
    }

    // macOS gives the case level only while the AirPods sit in the open case, so keep the last one seen.
    private static func rememberCaseLevels(_ entries: [[String: Any]]) {
        var levels = UserDefaults.standard.dictionary(forKey: PrefKey.lastCaseLevels) as? [String: Int] ?? [:]
        for (name, info) in entries.flatMap({ $0 }) {
            guard let info = info as? [String: Any], let level = percent(info["device_batteryLevelCase"]) else { continue }
            levels[deviceID(name: name, info: info)] = level
        }
        UserDefaults.standard.set(levels, forKey: PrefKey.lastCaseLevels)
    }

    private static func lastCaseLevel(for id: String) -> Int? {
        (UserDefaults.standard.dictionary(forKey: PrefKey.lastCaseLevels) as? [String: Int])?[id]
    }

    private static func deviceID(name: String, info: [String: Any]) -> String {
        (info["device_address"] as? String).map(Device.normalizedAddress) ?? name
    }

    private static let batteryKeys: [(String, BatteryPart)] = [
        ("device_batteryLevelMain", .main),
        ("device_batteryLevelLeft", .left),
        ("device_batteryLevelRight", .right),
        ("device_batteryLevelCase", .chargingCase),
    ]

    private static func device(named name: String, info: [String: Any]) -> Device? {
        var batteries = batteryKeys.compactMap { key, part in
            percent(info[key]).map { Battery(part: part, level: $0) }
        }
        guard !batteries.isEmpty else { return nil }
        let id = deviceID(name: name, info: info)
        let hasBuds = batteries.contains { $0.part == .left || $0.part == .right }
        let hasCase = batteries.contains { $0.part == .chargingCase }
        if hasBuds, !hasCase, let level = lastCaseLevel(for: id) {
            batteries.append(Battery(part: .chargingCase, level: level, isStale: true))
        }
        let kind = DeviceKind.guess(
            name: name,
            minorType: info["device_minorType"] as? String,
            productID: info["device_productID"] as? String
        )
        return Device(id: id, name: name, kind: kind, batteries: batteries)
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
