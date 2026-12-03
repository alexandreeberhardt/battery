import Foundation

enum PrefKey {
    static let menuLabel = "menuLabel"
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

func formattedPercent(_ level: Int) -> String {
    (Double(level) / 100).formatted(.percent.precision(.fractionLength(0)))
}
