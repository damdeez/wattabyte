import Foundation
import IOKit.ps

// Turns the untyped dictionaries macOS returns into model values.

typealias PowerProperties = [String: Any]

extension Battery {
    /// Creates a battery from an `IOPSGetPowerSourceDescription` dictionary.
    init?(description: PowerProperties) {
        guard
            let capacity = description[kIOPSCurrentCapacityKey] as? Int,
            let maxCapacity = description[kIOPSMaxCapacityKey] as? Int,
            maxCapacity > 0
        else {
            return nil
        }

        let isOnCharger = description[kIOPSPowerSourceStateKey] as? String == kIOPSACPowerValue
        let isCharging = description[kIOPSIsChargingKey] as? Bool ?? false
        let isCharged = description[kIOPSIsChargedKey] as? Bool ?? false

        let state: State
        let minutes: Int?
        if !isOnCharger {
            state = .discharging
            minutes = description[kIOPSTimeToEmptyKey] as? Int
        } else if isCharged {
            state = .full
            minutes = nil
        } else if isCharging {
            state = .charging
            minutes = description[kIOPSTimeToFullChargeKey] as? Int
        } else {
            state = .notCharging
            minutes = nil
        }

        self.init(
            level: Int((Double(capacity) / Double(maxCapacity) * 100).rounded()),
            state: state,
            // macOS reports -1 while it is still estimating.
            timeRemaining: minutes.flatMap { $0 > 0 ? .seconds($0 * 60) : nil }
        )
    }

    /// Adds the details only the battery's I/O Registry entry has.
    mutating func addDetails(from registry: PowerProperties) {
        cycleCount = registry["CycleCount"] as? Int

        let batteryData = registry["BatteryData"] as? PowerProperties ?? [:]
        let designCapacity = (batteryData["DesignCapacity"] ?? registry["DesignCapacity"]) as? Int
        let currentCapacity = (batteryData["NominalChargeCapacity"] ?? registry["NominalChargeCapacity"]) as? Int
        if let designCapacity, let currentCapacity, designCapacity > 0 {
            // New batteries often exceed their design capacity; System Settings caps this too.
            health = min(100, Int((Double(currentCapacity) / Double(designCapacity) * 100).rounded()))
        }
    }
}

extension Charger {
    /// Creates a charger from an `IOPSCopyExternalPowerAdapterDetails` dictionary.
    init(details: PowerProperties) {
        func text(_ key: String) -> String? {
            guard let value = details[key] as? String else {
                return nil
            }
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines.union(.controlCharacters))
            return trimmed.isEmpty ? nil : trimmed
        }

        self.init(
            ratedWatts: details[kIOPSPowerAdapterWattsKey] as? Int,
            ratedLevel: ElectricalLevel(
                millivolts: details["AdapterVoltage"],
                milliamps: details[kIOPSPowerAdapterCurrentKey]
            ),
            name: text("Name"),
            manufacturer: text("Manufacturer"),
            model: text("Model"),
            serialNumber: text("SerialString"),
            hardwareVersion: text("HwVersion"),
            firmwareVersion: text("FwVersion"),
            id: details[kIOPSPowerAdapterIDKey] as? Int,
            family: (details[kIOPSPowerAdapterFamilyKey] as? NSNumber)?.uint32Value,
            isWireless: details["IsWireless"] as? Bool ?? false
        )
    }
}

extension ElectricalLevel {
    init?(millivolts: Any?, milliamps: Any?) {
        guard let millivolts = millivolts as? Int, let milliamps = milliamps as? Int else {
            return nil
        }
        self.init(volts: Double(millivolts) / 1000, amps: Double(milliamps) / 1000)
    }
}
