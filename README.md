# Battery

The battery of your AirPods, mouse and keyboard, in the macOS menu bar.

The menu bar shows the device that will run out first, with its level (`14%`). Click it to see every connected device in the standard system panel, with the left AirPod, the right one and the case on their own lines.

**Nice thing:** when nothing is connected, the icon leaves the menu bar, so it stays clean.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/screenshot-dark.png">
    <img src="docs/screenshot-light.png" alt="Battery panel open under its menu bar item, listing AirPods Pro, a Magic Keyboard and a Magic Mouse" width="600">
  </picture>
</p>

## Features

- AirPods: left, right and case. macOS reports the case only while the AirPods sit in it, so the last known level stays, greyed out.
- Magic Mouse, Magic Keyboard and Magic Trackpad, over Bluetooth or a cable.
- Other Bluetooth devices that report their battery to macOS.
- Levels at 20% or less turn red.
- Reads the levels again every minute, when a device connects or disconnects, and when the Mac wakes up.
- Optional notification when a device drops to 10, 20 or 30%. Off by default; macOS asks for permission only when you turn it on.
- Follows light and dark mode and the system accent color.
- Interface in English or French, following the system language.
- No Dock icon, no window: it lives only in the menu bar.

## Requirements

- macOS 14 or later
- Swift 5.9 or later (the Xcode Command Line Tools are enough)

## Download

Grab `Battery.zip` from the [latest release](https://github.com/alexandreeberhardt/battery/releases/latest), unzip it and move `Battery.app` to `/Applications`.

The app is not notarized, so macOS blocks it the first time with "Apple could not verify Battery". Click Done, then open System Settings › Privacy & Security and click Open Anyway. Or run:

```sh
xattr -dr com.apple.quarantine /Applications/Battery.app
```

## Build from source

```sh
./build.sh
cp -R build/Battery.app ~/Applications/
open ~/Applications/Battery.app
```

`build.sh` compiles a release build, wraps it in an app bundle with `LSUIElement` set, and signs it ad hoc.

## Usage

- See the levels: click the item in the menu bar.
- Open settings or quit: right-click it.
- With no device connected, the item leaves the menu bar. Open the app again to reach its settings.

## Settings

<p align="center">
  <img src="docs/settings.png" alt="Battery settings window with the menu bar display, the low battery notification and launch at login" width="380">
</p>

- Menu bar: the device icon and its level, a battery icon and the level, or the battery icon alone.
- Low battery: never, or a notification at 10, 20 or 30%. The AirPods case is left out.
- Launch at login. Off until you turn it on.

Run `open Battery.app --args --settings` to open the settings window at launch, and `--sample` to show three made-up devices (that is how the screenshots are made).

## Where the levels come from

No private framework and no Bluetooth permission:

- `system_profiler SPBluetoothDataType -json` lists the connected devices with `device_batteryLevelLeft`, `Right`, `Case` and `Main`. This is where the AirPods levels come from.
- The IORegistry entries that carry a `BatteryPercent`, as `ioreg -r -k BatteryPercent` shows them. Magic accessories publish their level there, also over USB. When both sources know a device, this level wins.
- New connections are noticed through IOKit notifications for Magic accessories, and through the list of audio devices for AirPods and headphones.

macOS only shows what the device sends. AirPods often send their levels a few seconds after connecting, and the case level is not always there. Many third-party devices send nothing and do not show up.

## Project layout

```
Sources/Battery/BatteryApp.swift          menu bar item
Sources/Battery/AppDelegate.swift         right-click menu and settings window
Sources/Battery/DeviceListView.swift      panel with one row per device
Sources/Battery/MenuBarLabel.swift        icon and level shown in the menu bar
Sources/Battery/DeviceStore.swift         merges both sources, refreshes every minute
Sources/Battery/BluetoothReader.swift     reads system_profiler
Sources/Battery/RegistryReader.swift      reads BatteryPercent from the IORegistry
Sources/Battery/DeviceWatcher.swift       notices devices connecting and disconnecting
Sources/Battery/Device.swift              device, battery parts, icons
Sources/Battery/LowBatteryNotifier.swift  low battery notification
Sources/Battery/SettingsView.swift        settings window
Sources/Battery/Preferences.swift         setting keys and options
Sources/Battery/SampleData.swift          made-up devices for --sample
Resources/*.lproj                         interface translations
build.sh                                  builds build/Battery.app
release.sh                                builds a universal app and zips it
```

## License

[MIT](LICENSE)
