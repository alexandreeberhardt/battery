import SwiftUI

@main
struct BatteryApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = DeviceStore.shared
    @AppStorage(PrefKey.menuLabel) private var menuLabel = MenuLabelStyle.device

    var body: some Scene {
        // Nothing to show without a device, so the item leaves the menu bar until one connects.
        MenuBarExtra(isInserted: Binding(get: { store.lowestDevice != nil }, set: { _ in })) {
            DeviceListView(store: store)
        } label: {
            MenuBarLabel(style: menuLabel, device: store.lowestDevice)
        }
        .menuBarExtraStyle(.window)
    }
}
