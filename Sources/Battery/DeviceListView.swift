import SwiftUI

// The panel: one row per device, and one line per AirPod and case.
struct DeviceListView: View {
    @ObservedObject var store: DeviceStore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if store.devices.isEmpty {
                emptyState
            } else {
                ForEach(store.devices) { device in
                    DeviceRow(device: device)
                }
            }
        }
        .padding(14)
        .frame(width: 280, alignment: .leading)
        .onAppear { store.refresh() }
    }

    private var emptyState: some View {
        VStack(spacing: 6) {
            Image(systemName: "minus.plus.batteryblock")
                .font(.system(size: 22))
                .foregroundStyle(.secondary)
            Text("No devices")
                .font(.system(size: 13, weight: .semibold))
            Text("Connect AirPods, a mouse or a keyboard to see its battery.")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }
}

private struct DeviceRow: View {
    let device: Device

    private let iconSize: CGFloat = 28
    private let spacing: CGFloat = 10

    // A device with a single battery shows its level on the name line.
    private var singleLevel: Int? {
        device.batteries.count == 1 && device.batteries[0].part == .main ? device.batteries[0].level : nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: spacing) {
                Image(systemName: device.kind.symbol)
                    .font(.system(size: 13))
                    .frame(width: iconSize, height: iconSize)
                    .background(Circle().fill(Color.primary.opacity(0.08)))
                Text(device.name)
                    .font(.system(size: 13, weight: .medium))
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 8)
                if let singleLevel {
                    LevelView(level: singleLevel)
                }
            }
            if singleLevel == nil {
                ForEach(device.batteries, id: \.part) { battery in
                    partRow(battery)
                }
            }
        }
    }

    private func partRow(_ battery: Battery) -> some View {
        HStack(spacing: 6) {
            Image(systemName: device.kind.symbol(for: battery.part))
                .font(.system(size: 11))
                .frame(width: 16)
            Text(battery.part == .main ? device.name : battery.part.title)
                .font(.system(size: 12))
            Spacer(minLength: 8)
            LevelView(level: battery.level)
        }
        .foregroundStyle(.secondary)
        .opacity(battery.isStale ? 0.5 : 1)
        .help(battery.isStale ? String(localized: "Last known level") : "")
        .padding(.leading, iconSize + spacing)
    }
}

// The percentage and a small gauge in the accent color, red when the battery is low.
private struct LevelView: View {
    let level: Int

    private var color: Color {
        Device.isLow(level) ? .red : .accentColor
    }

    var body: some View {
        HStack(spacing: 6) {
            Text(formattedPercent(level))
                .font(.system(size: 12))
                .monospacedDigit()
                .foregroundStyle(Device.isLow(level) ? Color.red : Color.secondary)
                .frame(width: 40, alignment: .trailing)
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.12))
                Capsule().fill(color)
                    .frame(width: max(4, 32 * CGFloat(level) / 100))
            }
            .frame(width: 32, height: 6)
        }
    }
}
