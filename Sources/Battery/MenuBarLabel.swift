import SwiftUI

// The menu bar shows the device that runs out first, with its level.
struct MenuBarLabel: View {
    let style: MenuLabelStyle
    let device: Device?

    var body: some View {
        if let device, let level = device.lowestLevel {
            switch style {
            case .device:
                Image(systemName: device.kind.symbol)
                Text(formattedPercent(level))
            case .battery:
                Image(systemName: Self.batterySymbol(for: level))
                Text(formattedPercent(level))
            case .icon:
                Image(systemName: Self.batterySymbol(for: level))
            }
        } else {
            Image(systemName: "minus.plus.batteryblock")
        }
    }

    static func batterySymbol(for level: Int) -> String {
        switch level {
        case ..<13: "battery.0percent"
        case ..<38: "battery.25percent"
        case ..<63: "battery.50percent"
        case ..<88: "battery.75percent"
        default: "battery.100percent"
        }
    }
}
