import PowerKit
import SwiftUI

/// The big number, what it means, and the battery level next to it.
struct HeadlineView: View {
    let snapshot: PowerSnapshot

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 0) {
                Text(caption)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(snapshot.headlineWatts?.formattedAsWatts(fractionDigits: 1) ?? "–")
                    .font(.system(size: 34, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(snapshot.source.color)
            }
            .accessibilityElement(children: .combine)

            Spacer()

            if let battery = snapshot.battery {
                VStack(alignment: .trailing, spacing: 0) {
                    Text(battery.stateDescription)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 5) {
                        Image(systemName: battery.symbolName)
                            .accessibilityHidden(true)
                        Text(battery.level.formatted(.percent))
                            .monospacedDigit()
                    }
                    .font(.title3.weight(.medium))
                    .frame(height: 41)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    private var caption: LocalizedStringKey {
        switch snapshot.source {
        case .charger:
            "Power from charger"
        case .battery:
            "Power from battery"
        }
    }
}

extension Battery {
    fileprivate var stateDescription: LocalizedStringKey {
        switch state {
        case .charging:
            "Charging"
        case .full:
            "Fully charged"
        case .notCharging:
            "Not charging"
        case .discharging:
            "On battery"
        }
    }
}
