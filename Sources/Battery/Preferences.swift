import Foundation

enum PrefKey {
    static let menuLabel = "menuLabel"
    static let lowBatteryAlert = "lowBatteryAlert"
    static let lastCaseLevels = "lastCaseLevels"
}

enum MenuLabelStyle: String, CaseIterable, Identifiable {
    case device, battery, icon
    var id: Self { self }

    var title: String {
        switch self {
        case .device: String(localized: "Device and level")
        case .battery: String(localized: "Battery and level")
        case .icon: String(localized: "Battery only")
        }
    }
}

// Levels a notification can be sent at; 0 means never.
enum LowBatteryAlert {
    static let choices = [0, 10, 20, 30]

    static func title(for threshold: Int) -> String {
        threshold == 0 ? String(localized: "Never") : formattedPercent(threshold)
    }
}

func formattedPercent(_ level: Int) -> String {
    (Double(level) / 100).formatted(.percent.precision(.fractionLength(0)))
}
