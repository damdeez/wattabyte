import PowerKit
import SwiftUI

/// Where the power comes from and where it goes.
struct PowerFlowView: View {
    let snapshot: PowerSnapshot

    var body: some View {
        HStack(spacing: 8) {
            if snapshot.charger != nil {
                FlowTile(title: "Charger", symbolName: "powerplug.fill", watts: snapshot.inputWatts)
            }
            FlowTile(title: "Mac", symbolName: "laptopcomputer", watts: snapshot.systemWatts)
            if let battery = snapshot.battery {
                FlowTile(title: "Battery", symbolName: battery.symbolName, watts: battery.watts)
            }
        }
    }
}

private struct FlowTile: View {
    let title: LocalizedStringKey
    let symbolName: String
    let watts: Double?

    var body: some View {
        VStack(spacing: 3) {
            Image(systemName: symbolName)
                .foregroundStyle(.secondary)
                .frame(height: 18)
                .accessibilityHidden(true)
            Text(watts?.formattedAsWatts() ?? "–")
                .font(.body.weight(.medium))
                .monospacedDigit()
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(.quinary, in: .rect(cornerRadius: 10))
        .accessibilityElement(children: .combine)
    }
}
