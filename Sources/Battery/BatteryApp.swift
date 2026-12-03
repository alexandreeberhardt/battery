import SwiftUI

@main
struct BatteryApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = DeviceStore.shared
    @AppStorage(PrefKey.menuLabel) private var menuLabel = MenuLabelStyle.device

    var body: some Scene {
        MenuBarExtra {
            DeviceListView(store: store)
        } label: {
            MenuBarLabel(style: menuLabel, device: store.lowestDevice)
        }
        .menuBarExtraStyle(.window)
    }
}
