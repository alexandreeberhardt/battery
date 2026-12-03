import Foundation

// Devices shown with `--sample`, for screenshots on a Mac with nothing connected.
// The data goes through the same parser as the real system_profiler output.
enum SampleData {
    static func devices() -> [Device] {
        BluetoothReader.parse(Data(json.utf8))
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    private static let json = """
    {
      "SPBluetoothDataType" : [
        {
          "device_connected" : [
            {
              "AirPods Pro" : {
                "device_address" : "7C:F3:4D:00:00:01",
                "device_batteryLevelCase" : "54%",
                "device_batteryLevelLeft" : "82%",
                "device_batteryLevelRight" : "79%",
                "device_minorType" : "Headphones",
                "device_productID" : "0x2014",
                "device_vendorID" : "0x004C"
              }
            },
            {
              "Magic Keyboard" : {
                "device_address" : "7C:F3:4D:00:00:02",
                "device_batteryLevelMain" : "63%",
                "device_minorType" : "Keyboard",
                "device_productID" : "0x029C",
                "device_vendorID" : "0x004C"
              }
            },
            {
              "Magic Mouse" : {
                "device_address" : "7C:F3:4D:00:00:03",
                "device_batteryLevelMain" : "14%",
                "device_minorType" : "Mouse",
                "device_productID" : "0x0269",
                "device_vendorID" : "0x004C"
              }
            }
          ]
        }
      ]
    }
    """
}
