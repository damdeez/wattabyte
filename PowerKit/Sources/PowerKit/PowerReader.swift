import Foundation
import IOKit
import IOKit.ps

/// Something that can take a reading of the Mac's power.
@MainActor
public protocol PowerReading {
    func read() -> PowerSnapshot
}

/// Reads power data from this Mac.
///
/// Charge and charger details come from the public IOKit power source API. Live watts come
/// from the SMC, falling back to the slower I/O Registry telemetry when a sensor is missing.
@MainActor
public final class SystemPowerReader: PowerReading {
    private enum Sensor {
        static let inputPower: FourCharacterCode = "PDTR"
        static let systemPower: FourCharacterCode = "PSTR"
        static let batteryVoltage: FourCharacterCode = "B0AV"
        static let batteryCurrent: FourCharacterCode = "B0AC"
        static let batteryTemperature: FourCharacterCode = "TB0T"
    }

    private let smc = SMCConnection()

    public init() {}

    public func read() -> PowerSnapshot {
        let registry = batteryRegistryProperties()
        let telemetry = registry["PowerTelemetryData"] as? PowerProperties ?? [:]

        let powerSources = IOPSCopyPowerSourcesInfo().takeRetainedValue()
        let providingType = IOPSGetProvidingPowerSourceType(powerSources).takeUnretainedValue() as String
        let source: PowerSource = providingType == kIOPSACPowerValue ? .charger : .battery

        var battery = internalBattery(in: powerSources)
        battery?.addDetails(from: registry)
        battery?.watts = batteryWatts()
        battery?.temperature = smc?.number(for: Sensor.batteryTemperature)

        let charger = (IOPSCopyExternalPowerAdapterDetails()?.takeRetainedValue() as? PowerProperties)
            .map(Charger.init(details:))

        let inputWatts = charger == nil ? nil : watts(from: Sensor.inputPower, or: telemetry["SystemPowerIn"])
        let measuredSystemWatts = watts(from: Sensor.systemPower, or: telemetry["SystemLoad"])

        return PowerSnapshot(
            date: .now,
            source: source,
            inputWatts: inputWatts,
            systemWatts: Self.systemWatts(
                source: source,
                input: inputWatts,
                battery: battery?.watts,
                measured: measuredSystemWatts
            ),
            battery: battery,
            charger: charger
        )
    }

    /// The power the Mac uses.
    ///
    /// The system sensor trails the others by a second, so this is worked out from what the charger
    /// delivers and what the battery takes or gives. That way the readings always add up.
    nonisolated static func systemWatts(
        source: PowerSource,
        input: Double?,
        battery: Double?,
        measured: Double?
    ) -> Double? {
        guard let battery, let input = source == .battery ? 0 : input else {
            return measured
        }
        let watts = input - battery
        // Around plugging in or unplugging, the sensors can briefly disagree.
        return watts > 0 ? watts : measured
    }

    private func watts(from sensor: FourCharacterCode, or milliwatts: Any?) -> Double? {
        if let watts = smc?.number(for: sensor), watts >= 0 {
            return watts
        }
        return (milliwatts as? Int).map { Double($0) / 1000 }
    }

    private func batteryWatts() -> Double? {
        guard
            let millivolts = smc?.number(for: Sensor.batteryVoltage),
            let milliamps = smc?.number(for: Sensor.batteryCurrent)
        else {
            return nil
        }
        return millivolts * milliamps / 1_000_000
    }

    private func internalBattery(in powerSources: CFTypeRef) -> Battery? {
        let list = IOPSCopyPowerSourcesList(powerSources).takeRetainedValue() as [CFTypeRef]
        return list
            .compactMap { IOPSGetPowerSourceDescription(powerSources, $0)?.takeUnretainedValue() as? PowerProperties }
            .first { $0[kIOPSTypeKey] as? String == kIOPSInternalBatteryType }
            .flatMap(Battery.init(description:))
    }

    private func batteryRegistryProperties() -> PowerProperties {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        guard service != IO_OBJECT_NULL else {
            return [:]
        }
        defer {
            IOObjectRelease(service)
        }

        var properties: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(service, &properties, kCFAllocatorDefault, 0) == kIOReturnSuccess else {
            return [:]
        }
        return properties?.takeRetainedValue() as? PowerProperties ?? [:]
    }
}
