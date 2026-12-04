import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @AppStorage(PrefKey.menuLabel) private var menuLabel = MenuLabelStyle.device
    @AppStorage(PrefKey.lowBatteryAlert) private var lowBatteryAlert = 0

    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var notificationsDenied = false

    var body: some View {
        Form {
            Section("Menu bar") {
                Picker("Display", selection: $menuLabel) {
                    ForEach(MenuLabelStyle.allCases) { Text($0.title).tag($0) }
                }
            }

            Section("Low battery") {
                Picker("Notify at", selection: $lowBatteryAlert) {
                    ForEach(LowBatteryAlert.choices, id: \.self) { Text(LowBatteryAlert.title(for: $0)).tag($0) }
                }
                .onChange(of: lowBatteryAlert) {
                    guard lowBatteryAlert > 0 else { return }
                    Task {
                        let allowed = await LowBatteryNotifier.shared.requestPermission()
                        notificationsDenied = !allowed
                        if allowed {
                            LowBatteryNotifier.shared.check(DeviceStore.shared.devices)
                        } else {
                            lowBatteryAlert = 0
                        }
                    }
                }
                if notificationsDenied {
                    Text("Battery can't send notifications. Allow it in System Settings › Notifications.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section("General") {
                Toggle("Open at login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) {
                        setLaunchAtLogin(launchAtLogin)
                    }
                Button("Quit Battery") {
                    NSApp.terminate(nil)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 380)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }
}
