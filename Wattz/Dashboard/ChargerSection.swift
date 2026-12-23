import PowerKit
import SwiftUI

/// The connected charger: what it is and delivers now, with the technical fields behind "More details".
struct ChargerSection: View {
    let charger: Charger
    let snapshot: PowerSnapshot
    @State private var showsDetails = false

    var body: some View {
        DetailSection(title: "Charger") {
            DetailRow("Name", charger.name)
            DetailRow("Delivering now", snapshot.inputLevel?.formatted())
            if let chargerUse = snapshot.chargerUse, let ratedWatts = charger.ratedWatts {
                DetailRow(
                    "In use",
                    String(localized: "\(chargerUse.formatted(.percent.precision(.fractionLength(0)))) of \(Double(ratedWatts).formattedAsWatts())")
                )
            } else {
                DetailRow("Wattage", charger.ratedWatts.map { Double($0).formattedAsWatts() })
            }
            DetailRow("Port", charger.port?.name)
            DetailRow("Cable", charger.cable?.summary)

            DisclosureGroup("More details", isExpanded: $showsDetails) {
                ChargerDetails(charger: charger, isCharging: snapshot.battery?.state == .charging)
            }
            .disclosureGroupStyle(.compact)
        }
    }
}

/// The profiles the charger offers, and the fields System Information shows under Power.
private struct ChargerDetails: View {
    let charger: Charger
    let isCharging: Bool

    var body: some View {
        DetailRow("Charging", isCharging ? String(localized: "Yes") : String(localized: "No"))
        if charger.isWireless {
            DetailRow("Wireless", String(localized: "Yes"))
        }
        DetailRow("Maximum output", charger.ratedLevel?.formatted(fractionDigits: 0...1))
        ForEach(charger.profiles, id: \.self) { profile in
            DetailRow("\(profile.formattedVolts(fractionDigits: 0...1)) profile", profile.watts.formattedAsWatts())
        }
        DetailRow("Manufacturer", charger.manufacturer)
        DetailRow("Model", charger.model)
        DetailRow("Serial number", charger.serialNumber)
        DetailRow("Hardware version", charger.hardwareVersion)
        DetailRow("Firmware version", charger.firmwareVersion)
        DetailRow("ID", charger.id.map { String(format: "0x%04x", $0) })
        DetailRow("Family", charger.family.map { String(format: "0x%08x", $0) })
    }
}

private extension ChargerPort {
    /// The port's name, numbered only for USB-C because a Mac has a single MagSafe port.
    var name: String {
        kind == "USB-C" ? String(localized: "\(kind) port \(number)") : kind
    }
}

private extension Cable {
    /// What the cable reports, such as "Apple · 240 W · 80 Gbps".
    var summary: String? {
        let parts = [
            manufacturer,
            maximumWatts.map { Double($0).formattedAsWatts() },
            gigabitsPerSecond.map { $0 < 1 ? "\(($0 * 1000).formatted()) Mbps" : "\($0.formatted()) Gbps" }
        ].compactMap(\.self)
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

private extension ElectricalLevel {
    /// The voltage and current, such as "20.0 V · 0.65 A".
    func formatted() -> String {
        "\(formattedVolts(fractionDigits: 1...1)) · \(formattedAmps(fractionDigits: 2...2))"
    }

    func formatted(fractionDigits: ClosedRange<Int>) -> String {
        "\(formattedVolts(fractionDigits: fractionDigits)) · \(formattedAmps(fractionDigits: fractionDigits))"
    }

    func formattedVolts(fractionDigits: ClosedRange<Int>) -> String {
        Measurement(value: volts, unit: UnitElectricPotentialDifference.volts)
            .formatted(.measurement(
                width: .abbreviated,
                usage: .asProvided,
                numberFormatStyle: .number.precision(.fractionLength(fractionDigits))
            ))
    }

    func formattedAmps(fractionDigits: ClosedRange<Int>) -> String {
        Measurement(value: amps, unit: UnitElectricCurrent.amperes)
            .formatted(.measurement(
                width: .abbreviated,
                usage: .asProvided,
                numberFormatStyle: .number.precision(.fractionLength(fractionDigits))
            ))
    }
}
