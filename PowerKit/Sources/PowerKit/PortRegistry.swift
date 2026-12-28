import Foundation

/// What the Mac's ports know about the devices and cables plugged into them.
///
/// Apple doesn't document these I/O Registry entries, so every value is optional.
struct PortRegistry {
    /// The power supplies found on each port, with the profiles they offer.
    var powerSources: [PowerProperties] = []
    /// How the connected devices identify themselves over USB Power Delivery.
    var devices: [PowerProperties] = []
    /// How the connected cables identify themselves over USB Power Delivery.
    var cables: [PowerProperties] = []
    var thunderboltDevices: [PowerProperties] = []

    static func current() -> PortRegistry {
        PortRegistry(
            powerSources: IORegistry.properties(ofClass: "IOPortFeaturePowerSource"),
            devices: IORegistry.properties(ofClass: "IOPortTransportComponentCCUSBPDSOP"),
            cables: IORegistry.properties(ofClass: "IOPortTransportComponentCCUSBPDSOPp"),
            thunderboltDevices: IORegistry.properties(ofClass: "IOThunderboltSwitch")
        )
    }
}

extension Charger {
    /// Adds what the port the charger is connected to knows about it.
    mutating func addDetails(from registry: PortRegistry) {
        let supplies = registry.powerSources.filter { $0["PowerSourceName"] as? String == "USB-PD" }
        // With several supplies connected, the one in use offers exactly what this charger negotiated.
        let matches = supplies.filter { supply in
            ratedLevel.map(ElectricalLevel.profiles(of: supply).contains) ?? false
        }
        guard let supply = matches.count == 1 ? matches.first : supplies.count == 1 ? supplies.first : nil else {
            return
        }

        profiles = ElectricalLevel.profiles(of: supply)
        port = ChargerPort(properties: supply)

        let device = registry.devices.first { ChargerPort(properties: $0) == port }
        if let vendorID = device?["Vendor ID"] as? Int {
            manufacturer = manufacturer ?? USBVendor.name(for: vendorID)

            // Displays and docks give their name over Thunderbolt, under the same IDs.
            let thunderboltDevice = registry.thunderboltDevices.first {
                $0["Device Vendor ID"] as? Int == vendorID
                    && $0["Device Model ID"] as? Int == device?["Product ID"] as? Int
            }
            let thunderboltName = thunderboltDevice?["Device Model Name"] as? String
            name = name ?? thunderboltName?.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        cable = registry.cables
            .first { ChargerPort(properties: $0) == port }
            .flatMap(Cable.init(properties:))
    }
}

extension ElectricalLevel {
    fileprivate static func profiles(of supply: PowerProperties) -> [ElectricalLevel] {
        // The registry stores the options as a set, so they arrive in no particular order.
        let options = supply["PowerSourceOptions"] as? NSSet ?? []
        return
            options
            .compactMap { $0 as? PowerProperties }
            .compactMap { ElectricalLevel(millivolts: $0["Voltage (mV)"], milliamps: $0["Max Current (mA)"]) }
            .sorted { $0.volts < $1.volts }
    }
}

extension ChargerPort {
    fileprivate init?(properties: PowerProperties) {
        guard
            let kind = properties["ParentPortTypeDescription"] as? String,
            let number = properties["ParentPortNumber"] as? Int
        else {
            return nil
        }
        self.init(kind: kind, number: number)
    }
}

extension Cable {
    /// Decodes the cable's answer to a USB Power Delivery "Discover Identity" request.
    init?(properties: PowerProperties) {
        let metadata = properties["Metadata"] as? PowerProperties ?? [:]
        // The fourth object describes the cable: USB PD specification, "Passive Cable VDO".
        guard
            let objects = metadata["VDOs"] as? [Data], objects.count > 3, objects[3].count == 4
        else {
            return nil
        }
        let description = objects[3].reversed().reduce(UInt32(0)) { $0 << 8 | UInt32($1) }

        let supportsExtendedPower = description >> 17 & 1 == 1
        let maximumWatts: Int? =
            switch description >> 5 & 0b11 {
            case 1:
                60
            case 2:
                supportsExtendedPower ? 240 : 100
            default:
                nil
            }
        let gigabitsPerSecond: Double? =
            switch description & 0b111 {
            case 0:
                0.48
            case 1:
                5
            case 2:
                20
            case 3:
                40
            case 4:
                80
            default:
                nil
            }

        self.init(
            manufacturer: (properties["Vendor ID"] as? Int).flatMap(USBVendor.name(for:)),
            maximumWatts: maximumWatts,
            gigabitsPerSecond: gigabitsPerSecond
        )
    }
}

/// Names for the vendor IDs of common charger, display and cable makers.
enum USBVendor {
    private static let names = [
        0x03F0: "HP",
        0x043E: "LG",
        0x045E: "Microsoft",
        0x04E8: "Samsung",
        0x050D: "Belkin",
        0x05AC: "Apple",
        0x17EF: "Lenovo",
        0x18D1: "Google",
        0x291A: "Anker",
        0x413C: "Dell",
    ]

    static func name(for id: Int) -> String? {
        names[id]
    }
}
