import Foundation
import IOKit.ps
import Testing

@testable import PowerKit

@Suite("SMC values")
struct SMCValueTests {
    @Test(
        "Decodes the types the sensors use",
        arguments: [
            (SMCValue(type: "flt ", bytes: [0x00, 0x00, 0xDC, 0x41]), 27.5),
            (SMCValue(type: "ui16", bytes: [0x0C, 0x34]), 13324),
            (SMCValue(type: "si16", bytes: [0xF9, 0xFF]), -7),
            (SMCValue(type: "ui8 ", bytes: [0x2A]), 42),
        ] as [(SMCValue, Double)])
    func decodes(value: SMCValue, expected: Double) {
        #expect(value.number == expected)
    }

    @Test(
        "Rejects unknown types, wrong sizes and non-finite numbers",
        arguments: [
            SMCValue(type: "ch8*", bytes: [0x41]),
            SMCValue(type: "ui16", bytes: [0x41]),
            SMCValue(type: "flt ", bytes: [0x00, 0x00, 0x80, 0x7F]),
        ])
    func rejects(value: SMCValue) {
        #expect(value.number == nil)
    }
}

@Suite("Parsing")
struct ParsingTests {
    private func description(_ changes: PowerProperties) -> PowerProperties {
        let base: PowerProperties = [
            kIOPSCurrentCapacityKey: 82,
            kIOPSMaxCapacityKey: 100,
            kIOPSPowerSourceStateKey: kIOPSACPowerValue,
        ]
        return base.merging(changes) { $1 }
    }

    @Test func discharging() {
        let battery = Battery(
            description: description([
                kIOPSPowerSourceStateKey: kIOPSBatteryPowerValue,
                kIOPSTimeToEmptyKey: 342,
            ]))
        #expect(battery == Battery(level: 82, state: .discharging, timeRemaining: .seconds(342 * 60)))
    }

    @Test func charging() {
        let battery = Battery(description: description([kIOPSIsChargingKey: true, kIOPSTimeToFullChargeKey: 45]))
        #expect(battery == Battery(level: 82, state: .charging, timeRemaining: .seconds(45 * 60)))
    }

    @Test func pluggedInButHoldingCharge() {
        #expect(Battery(description: description([:]))?.state == .notCharging)
    }

    @Test func full() {
        #expect(Battery(description: description([kIOPSIsChargedKey: true]))?.state == .full)
    }

    @Test("An estimate that isn't ready is left out")
    func unknownTime() {
        let battery = Battery(description: description([kIOPSIsChargingKey: true, kIOPSTimeToFullChargeKey: -1]))
        #expect(battery?.timeRemaining == nil)
    }

    @Test func missingCapacity() {
        #expect(Battery(description: [:]) == nil)
    }

    @Test("Health is relative to design capacity and never above 100%", arguments: [(8954, 100), (7252, 85)])
    func health(capacity: Int, expected: Int) {
        var battery = Battery(level: 82, state: .full)
        battery.addDetails(from: [
            "CycleCount": 5,
            "BatteryData": ["DesignCapacity": 8532, "NominalChargeCapacity": capacity],
        ])
        #expect(battery.health == expected)
        #expect(battery.cycleCount == 5)
    }

    @Test("A generic USB-C charger leaves out what it doesn't report")
    func genericCharger() {
        let charger = Charger(details: [
            "Watts": 94,
            "AdapterVoltage": 20000,
            "Current": 4700,
            "AdapterID": 0,
            "FamilyCode": NSNumber(value: UInt64(18_446_744_073_172_697_098)),
            "Name": " ",
        ])
        let ratedLevel = ElectricalLevel(volts: 20, amps: 4.7)
        #expect(charger == Charger(ratedWatts: 94, ratedLevel: ratedLevel, id: 0, family: 0xE000_400A))
    }
}

@Suite("System power")
struct SystemPowerTests {
    @Test("On the charger, the Mac uses what the battery doesn't take")
    func onCharger() {
        let watts = SystemPowerReader.systemWatts(source: .charger, input: 88, battery: 64, measured: 80)
        #expect(watts == 24)
    }

    @Test("A battery helping an overloaded charger adds to what the Mac uses")
    func batteryAssist() {
        let watts = SystemPowerReader.systemWatts(source: .charger, input: 60, battery: -15, measured: 60)
        #expect(watts == 75)
    }

    @Test("On battery, the Mac uses what the battery gives")
    func onBattery() {
        #expect(SystemPowerReader.systemWatts(source: .battery, input: nil, battery: -25, measured: 21) == 25)
    }

    @Test func fallsBackToTheMeasurement() {
        #expect(SystemPowerReader.systemWatts(source: .battery, input: nil, battery: 0, measured: 9.2) == 9.2)
        #expect(SystemPowerReader.systemWatts(source: .charger, input: 30, battery: nil, measured: 28) == 28)
    }
}

@Suite("History")
struct PowerHistoryTests {
    private let start = Date(timeIntervalSinceReferenceDate: 0)

    private func snapshot(at offset: TimeInterval, source: PowerSource = .charger) -> PowerSnapshot {
        PowerSnapshot(date: start + offset, source: source, inputWatts: 30, systemWatts: 10)
    }

    @Test func dropsSamplesOutsideTheWindow() {
        var history = PowerHistory(window: 5)
        for offset in 0...9 {
            history.append(snapshot(at: TimeInterval(offset)))
        }
        #expect(history.samples.map(\.date) == (4...9).map { start + TimeInterval($0) })
    }

    @Test("Changing source or sleeping starts a new line")
    func breaksRuns() {
        var history = PowerHistory()
        history.append(snapshot(at: 0))
        history.append(snapshot(at: 1))
        history.append(snapshot(at: 2, source: .battery))
        history.append(snapshot(at: 60, source: .battery))
        #expect(history.samples.map(\.run) == [0, 0, 1, 2])
        #expect(history.samples.map(\.watts) == [30, 30, 10, 10])
    }

    @Test func findsNearestSample() {
        var history = PowerHistory()
        history.append(snapshot(at: 0))
        history.append(snapshot(at: 2))
        #expect(history.sample(nearest: start + 1.4)?.date == start + 2)
    }

    @Test func ignoresMissingReadings() {
        var history = PowerHistory()
        history.append(PowerSnapshot(date: start, source: .charger))
        #expect(history.samples.isEmpty)
    }
}

@Suite("Menu bar content")
struct StatusItemContentTests {
    private let plugged = PowerSnapshot(
        date: .now, source: .charger, inputWatts: 27.4, systemWatts: 25,
        battery: Battery(level: 82, state: .charging)
    )
    private let unplugged = PowerSnapshot(
        date: .now, source: .battery, systemWatts: 9.2,
        battery: Battery(level: 82, state: .discharging)
    )

    @Test func batteryMode() {
        let content = StatusItemContent(snapshot: unplugged, mode: .battery)
        #expect(content.title == 82.formatted(.percent))
        #expect(content.symbolName == "battery.75percent")
    }

    @Test("Power mode fills the bolt when plugged in and outlines it on battery")
    func powerMode() {
        let charging = StatusItemContent(snapshot: plugged, mode: .power)
        #expect(charging.title == 27.0.formattedAsWatts())
        #expect(charging.symbolName == "bolt.fill")

        let draining = StatusItemContent(snapshot: unplugged, mode: .power)
        #expect(draining.title == "\u{2007}" + 9.0.formattedAsWatts())
        #expect(draining.symbolName == "bolt")
    }

    @Test("One and two digits take the same number of characters", arguments: [0.0, 9.2, 9.6, 27.4])
    func reservesTwoDigits(watts: Double) {
        let snapshot = PowerSnapshot(date: .now, source: .battery, systemWatts: watts)
        let content = StatusItemContent(snapshot: snapshot, mode: .power)
        #expect(content.title.count == 27.0.formattedAsWatts().count)
        #expect(!content.accessibilityLabel.contains("\u{2007}"))
    }

    @Test func modesAlternate() {
        #expect(DisplayMode.battery.next == .power)
        #expect(DisplayMode.power.next == .battery)
    }

    @Test func formatsWatts() {
        let english = Locale(identifier: "en_US")
        #expect(27.44.formattedAsWatts(fractionDigits: 1, locale: english) == "27.4 W")
        #expect((-0.2).formattedAsWatts(locale: english) == "0 W")
    }
}

@Suite("Monitor")
@MainActor
struct PowerMonitorTests {
    private final class StubReader: PowerReading {
        var watts = 20.0

        func read() -> PowerSnapshot {
            PowerSnapshot(date: .now, source: .charger, inputWatts: watts)
        }
    }

    @Test func refreshPublishesTheLatestReading() {
        let reader = StubReader()
        let monitor = PowerMonitor(reader: reader)
        #expect(monitor.snapshot.headlineWatts == 20)

        reader.watts = 35
        monitor.refresh()
        #expect(monitor.snapshot.headlineWatts == 35)
        #expect(monitor.history.samples.map(\.watts) == [20, 35])
    }
}
