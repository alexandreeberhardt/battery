import AppKit
import CoreAudio
import IOKit

// Calls back when an accessory appears or goes away, without asking for Bluetooth access:
// Magic accessories show up in the IORegistry, AirPods and headphones as audio devices.
final class DeviceWatcher {
    private let onChange: () -> Void
    private var port: IONotificationPortRef?
    private var iterators: [io_iterator_t] = []
    private var audioAddress = AudioObjectPropertyAddress(
        mSelector: kAudioHardwarePropertyDevices,
        mScope: kAudioObjectPropertyScopeGlobal,
        mElement: kAudioObjectPropertyElementMain
    )
    private var audioListener: AudioObjectPropertyListenerBlock?
    private var wakeObserver: NSObjectProtocol?

    init(onChange: @escaping () -> Void) {
        self.onChange = onChange
        watchRegistry()
        watchAudioDevices()
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { _ in onChange() }
    }

    deinit {
        iterators.forEach { IOObjectRelease($0) }
        if let port { IONotificationPortDestroy(port) }
        if let audioListener {
            AudioObjectRemovePropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &audioAddress, .main, audioListener)
        }
        if let wakeObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(wakeObserver)
        }
    }

    private func watchRegistry() {
        guard let port = IONotificationPortCreate(kIOMainPortDefault) else { return }
        self.port = port
        IONotificationPortSetDispatchQueue(port, .main)
        let context = Unmanaged.passUnretained(self).toOpaque()
        let callback: IOServiceMatchingCallback = { context, iterator in
            DeviceWatcher.drain(iterator)
            guard let context else { return }
            Unmanaged<DeviceWatcher>.fromOpaque(context).takeUnretainedValue().onChange()
        }
        // Magic accessories may publish their level only after they appear, so their class is watched too.
        // Each call consumes its matching dictionary, so a new one is made every time.
        let matchings: [() -> CFDictionary] = [
            RegistryReader.matching,
            { IOServiceMatching("AppleDeviceManagementHIDEventService") },
        ]
        for matching in matchings {
            for type in [kIOFirstMatchNotification, kIOTerminatedNotification] {
                var iterator: io_iterator_t = 0
                guard IOServiceAddMatchingNotification(port, type, matching(), callback, context, &iterator) == KERN_SUCCESS else { continue }
                // Going through the current entries arms the notification.
                DeviceWatcher.drain(iterator)
                iterators.append(iterator)
            }
        }
    }

    private func watchAudioDevices() {
        let listener: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            self?.onChange()
        }
        let status = AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &audioAddress, .main, listener)
        if status == noErr {
            audioListener = listener
        }
    }

    private static func drain(_ iterator: io_iterator_t) {
        while case let entry = IOIteratorNext(iterator), entry != 0 {
            IOObjectRelease(entry)
        }
    }
}
