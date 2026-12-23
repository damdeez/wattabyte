import PowerKit
import SwiftUI

struct BatterySection: View {
    let battery: Battery

    var body: some View {
        DetailSection(title: "Battery") {
            if let timeRemaining = battery.timeRemaining {
                DetailRow(
                    battery.state == .charging ? "Time until full" : "Time remaining",
                    timeRemaining.formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
                )
            }
            DetailRow("Maximum capacity", battery.health?.formatted(.percent))
            DetailRow("Cycle count", battery.cycleCount?.formatted())
            DetailRow("Temperature", battery.temperature.map(formattedTemperature))
        }
    }

    private func formattedTemperature(_ celsius: Double) -> String {
        Measurement(value: celsius, unit: UnitTemperature.celsius)
            .formatted(.measurement(width: .abbreviated, numberFormatStyle: .number.precision(.fractionLength(0))))
    }
}

/// The connected charger, with the same fields as System Information > Power.
struct ChargerSection: View {
    let charger: Charger
    let isCharging: Bool

    var body: some View {
        DetailSection(title: "Charger") {
            DetailRow("Wattage", charger.ratedWatts.map { Double($0).formattedAsWatts() })
            DetailRow("Output", output)
            DetailRow("Charging", isCharging ? String(localized: "Yes") : String(localized: "No"))
            if charger.isWireless {
                DetailRow("Wireless", String(localized: "Yes"))
            }
            DetailRow("Name", charger.name)
            DetailRow("Manufacturer", charger.manufacturer)
            DetailRow("Model", charger.model)
            DetailRow("Serial number", charger.serialNumber)
            DetailRow("Hardware version", charger.hardwareVersion)
            DetailRow("Firmware version", charger.firmwareVersion)
            DetailRow("ID", charger.id.map { String(format: "0x%04x", $0) })
            DetailRow("Family", charger.family.map { String(format: "0x%08x", $0) })
        }
    }

    private var output: String? {
        guard let volts = charger.volts, let amps = charger.amps else {
            return nil
        }
        let voltage = Measurement(value: volts, unit: UnitElectricPotentialDifference.volts)
        let current = Measurement(value: amps, unit: UnitElectricCurrent.amperes)
        return "\(voltage.formatted(.measurement(width: .abbreviated))) · "
            + current.formatted(.measurement(width: .abbreviated))
    }
}

/// A label and its value. Shows nothing when the Mac or charger doesn't report the value.
private struct DetailRow: View {
    let title: LocalizedStringKey
    let value: String?

    init(_ title: LocalizedStringKey, _ value: String?) {
        self.title = title
        self.value = value
    }

    var body: some View {
        if let value {
            LabeledContent(title) {
                Text(value)
                    .foregroundStyle(.primary)
                    .monospacedDigit()
                    .textSelection(.enabled)
            }
            .labeledContentStyle(.spread)
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
    }
}
