import Foundation

// Holds the devices shown in the panel and reads them again every minute and on every change.
@MainActor
final class DeviceStore: ObservableObject {
    static let shared = DeviceStore()

    @Published private(set) var devices: [Device] = []

    private var timer: Timer?
    private var watcher: DeviceWatcher?
    private var isReading = false
    private var needsAnotherRead = false
    private let usesSample = CommandLine.arguments.contains("--sample")

    // The device whose level runs out first, shown in the menu bar.
    var lowestDevice: Device? {
        devices
            .compactMap { device in device.lowestLevel.map { (device, $0) } }
            .min { $0.1 < $1.1 }?.0
    }

    func start() {
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        // The watcher calls back on the main queue.
        watcher = DeviceWatcher { [weak self] in
            MainActor.assumeIsolated { self?.refreshAfterChange() }
        }
    }

    func refresh() {
        guard !isReading else {
            needsAnotherRead = true
            return
        }
        isReading = true
        let usesSample = usesSample
        Task {
            let devices = await Task.detached {
                usesSample ? SampleData.devices() : DeviceStore.readAll()
            }.value
            if devices != self.devices {
                self.devices = devices
            }
            LowBatteryNotifier.shared.check(devices)
            isReading = false
            if needsAnotherRead {
                needsAnotherRead = false
                refresh()
            }
        }
    }

    // A device reports its level a few seconds after it connects, so look again a little later.
    private func refreshAfterChange() {
        refresh()
        for delay in [3.0, 10.0] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                self?.refresh()
            }
        }
    }

    // system_profiler knows every Bluetooth device and the AirPods parts; the IORegistry has a fresher
    // level for Magic accessories and also sees them over USB. Same address (or name), same device.
    nonisolated static func readAll() -> [Device] {
        var devices = BluetoothReader.read()
        for accessory in RegistryReader.read() {
            let index = devices.firstIndex { $0.id == accessory.id } ?? devices.firstIndex { $0.name == accessory.name }
            if let index {
                let others = devices[index].batteries.filter { $0.part != .main }
                devices[index].batteries = accessory.batteries + others
            } else {
                devices.append(accessory)
            }
        }
        return devices.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}
