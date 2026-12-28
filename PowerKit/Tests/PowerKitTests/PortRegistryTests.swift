import Foundation
import Testing

@testable import PowerKit

/// The values come from a MacBook Pro charging from a Studio Display.
@Suite("Port registry")
struct PortRegistryTests {
    private let usbC = ChargerPort(kind: "USB-C", number: 3)

    private func onPort(_ port: ChargerPort, _ properties: PowerProperties) -> PowerProperties {
        properties.merging(["ParentPortTypeDescription": port.kind, "ParentPortNumber": port.number]) { $1 }
    }

    private func supply(on port: ChargerPort, _ levels: [(millivolts: Int, milliamps: Int)]) -> PowerProperties {
        onPort(
            port,
            [
                "PowerSourceName": "USB-PD",
                "PowerSourceOptions": NSSet(
                    array: levels.map {
                        ["Voltage (mV)": $0.millivolts, "Max Current (mA)": $0.milliamps]
                    }),
            ])
    }

    private var studioDisplay: PortRegistry {
        PortRegistry(
            powerSources: [
                supply(on: usbC, [(15000, 3000), (20000, 4700), (5000, 3000), (9000, 3000)]),
                onPort(usbC, ["PowerSourceName": "Brick ID"]),
            ],
            devices: [onPort(usbC, ["Vendor ID": 0x05AC, "Product ID": 0x7902])],
            cables: [cable([0x44, 0x26, 0x0A, 0x11])],
            thunderboltDevices: [
                ["Device Vendor ID": 0, "Device Model ID": 0, "Device Model Name": "iOS"],
                ["Device Vendor ID": 0x05AC, "Device Model ID": 0x7902, "Device Model Name": "Studio Display "],
            ]
        )
    }

    private func cable(_ description: [UInt8], vendorID: Int = 0x05AC) -> PowerProperties {
        onPort(
            usbC,
            [
                "Vendor ID": vendorID,
                "Metadata": ["VDOs": [Data(count: 4), Data(count: 4), Data(count: 4), Data(description)]],
            ])
    }

    private let genericCharger = Charger(ratedWatts: 94, ratedLevel: ElectricalLevel(volts: 20, amps: 4.7))

    @Test func identifiesTheDisplay() {
        var charger = genericCharger
        charger.addDetails(from: studioDisplay)
        #expect(charger.name == "Studio Display")
        #expect(charger.manufacturer == "Apple")
        #expect(charger.port == usbC)
        #expect(charger.profiles.map(\.volts) == [5, 9, 15, 20])
        #expect(charger.cable == Cable(manufacturer: "Apple", maximumWatts: 240, gigabitsPerSecond: 80))
    }

    @Test("What the charger says about itself wins")
    func keepsReportedName() {
        var charger = genericCharger
        charger.name = "96W USB-C Power Adapter"
        charger.manufacturer = "Apple Inc."
        charger.addDetails(from: studioDisplay)
        #expect(charger.name == "96W USB-C Power Adapter")
        #expect(charger.manufacturer == "Apple Inc.")
    }

    @Test("With two supplies connected, picks the one in use")
    func picksActiveSupply() {
        let magSafe = ChargerPort(kind: "MagSafe 3", number: 1)
        var registry = studioDisplay
        registry.powerSources.append(supply(on: magSafe, [(5000, 3000), (20000, 7000)]))

        var charger = Charger(ratedWatts: 140, ratedLevel: ElectricalLevel(volts: 20, amps: 7))
        charger.addDetails(from: registry)
        #expect(charger.port == magSafe)
        #expect(charger.name == nil)
        #expect(charger.cable == nil)
    }

    @Test("Doesn't guess when the supply in use is unclear")
    func ambiguousSupply() {
        var registry = studioDisplay
        registry.powerSources.append(supply(on: ChargerPort(kind: "USB-C", number: 1), [(20000, 4700)]))
        var charger = genericCharger
        charger.addDetails(from: registry)
        #expect(charger == genericCharger)
    }

    @Test func chargerUse() {
        var snapshot = PowerSnapshot(date: .now, source: .charger, inputWatts: 47, charger: genericCharger)
        #expect(snapshot.chargerUse == 0.5)
        snapshot.charger?.ratedWatts = 0
        #expect(snapshot.chargerUse == nil)
    }

    @Test func emptyRegistryChangesNothing() {
        var charger = genericCharger
        charger.addDetails(from: PortRegistry())
        #expect(charger == genericCharger)
    }

    @Test(
        "Decodes cable ratings",
        arguments: [
            (UInt8(0b0010_0000), UInt8(0), 60, 0.48),
            (UInt8(0b0100_0011), UInt8(0), 100, 40),
            (UInt8(0b0100_0010), UInt8(0b10), 240, 20),
        ])
    func cableRatings(low: UInt8, high: UInt8, watts: Int, speed: Double) {
        let decoded = Cable(properties: cable([low, 0, high, 0], vendorID: 0xFFFF))
        #expect(decoded == Cable(maximumWatts: watts, gigabitsPerSecond: speed))
    }

    @Test func cableWithoutDescription() {
        #expect(Cable(properties: ["Vendor ID": 0x05AC]) == nil)
    }
}
