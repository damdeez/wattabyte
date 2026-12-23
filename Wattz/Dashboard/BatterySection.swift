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
