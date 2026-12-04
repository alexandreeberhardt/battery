import Foundation

// One battery inside a device: the device itself, one AirPod, or the AirPods case.
enum BatteryPart: String {
    case main, left, right, chargingCase

    var title: String {
        switch self {
        case .main: ""
        case .left: String(localized: "Left")
        case .right: String(localized: "Right")
        case .chargingCase: String(localized: "Case")
        }
    }
}

struct Battery: Hashable {
    let part: BatteryPart
    let level: Int
    // A level remembered from earlier, which may no longer be true.
    var isStale = false
}

struct Device: Identifiable, Hashable {
    // The Bluetooth address when known, otherwise the name.
    let id: String
    let name: String
    let kind: DeviceKind
    var batteries: [Battery]

    // The level that runs out first: the device itself or the emptier AirPod. The case is left out.
    var lowestLevel: Int? {
        batteries.filter { $0.part != .chargingCase }.map(\.level).min()
    }

    static func isLow(_ level: Int) -> Bool {
        level <= 20
    }

    // system_profiler writes addresses as AA:BB:..., the IORegistry as aa-bb-...
    static func normalizedAddress(_ address: String) -> String {
        address.uppercased().replacingOccurrences(of: "-", with: ":")
    }
}

enum DeviceKind {
    case airPods, airPodsPro, airPodsMax, headphones, mouse, keyboard, trackpad, gameController, other

    // Apple product IDs seen in system_profiler; other models are recognized by name.
    private static let productIDs: [String: DeviceKind] = [
        "0x2002": .airPods, "0x200f": .airPods, "0x2013": .airPods,
        "0x200e": .airPodsPro, "0x2014": .airPodsPro, "0x2024": .airPodsPro,
        "0x200a": .airPodsMax,
    ]

    static func guess(name: String, minorType: String? = nil, productID: String? = nil) -> DeviceKind {
        if let productID, let kind = productIDs[productID.lowercased()] {
            return kind
        }
        let text = (name + " " + (minorType ?? "")).lowercased()
        let rules: [(String, DeviceKind)] = [
            ("airpods pro", .airPodsPro), ("airpods max", .airPodsMax), ("airpods", .airPods),
            ("trackpad", .trackpad), ("mouse", .mouse), ("souris", .mouse),
            ("keyboard", .keyboard), ("clavier", .keyboard),
            ("headphones", .headphones), ("headset", .headphones), ("beats", .headphones),
            ("gamepad", .gameController), ("controller", .gameController),
        ]
        return rules.first { text.contains($0.0) }?.1 ?? .other
    }

    var symbol: String {
        switch self {
        case .airPods: "airpods"
        case .airPodsPro: "airpodspro"
        case .airPodsMax: "airpodsmax"
        case .headphones: "headphones"
        case .mouse: "magicmouse"
        case .keyboard: "keyboard"
        case .trackpad: "rectangle.and.hand.point.up.left"
        case .gameController: "gamecontroller"
        case .other: "dot.radiowaves.left.and.right"
        }
    }

    func symbol(for part: BatteryPart) -> String {
        let pro = self == .airPodsPro
        switch part {
        case .main: return symbol
        case .left: return pro ? "airpodpro.left" : "airpod.left"
        case .right: return pro ? "airpodpro.right" : "airpod.right"
        case .chargingCase: return pro ? "airpodspro.chargingcase.wireless" : "airpods.chargingcase"
        }
    }
}
