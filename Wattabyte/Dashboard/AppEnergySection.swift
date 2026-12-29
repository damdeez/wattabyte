import AppKit
import PowerKit
import SwiftUI

/// The apps using significant energy, like the list in the system's battery menu.
struct AppEnergySection: View {
    private static let maximumCount = 5

    let significantUse: [AppEnergyUse]

    var body: some View {
        Group {
            if significantUse.isEmpty {
                Text("No apps using significant energy")
                    .foregroundStyle(.secondary)
            } else {
                DetailSection(title: "Using significant energy") {
                    ForEach(significantUse.prefix(Self.maximumCount)) { use in
                        AppEnergyRow(use: use)
                    }
                }
            }
        }
        .help("Estimated average over the last minute")
    }
}

private struct AppEnergyRow: View {
    let use: AppEnergyUse

    var body: some View {
        LabeledContent {
            Text(use.watts.formattedAsWatts(fractionDigits: 1))
                .foregroundStyle(.secondary)
                .monospacedDigit()
        } label: {
            HStack(spacing: 6) {
                if let icon = NSRunningApplication(processIdentifier: use.app.processID)?.icon {
                    Image(nsImage: icon)
                        .resizable()
                        .frame(width: 18, height: 18)
                        .accessibilityHidden(true)
                }
                Text(use.app.name)
            }
        }
        .labeledContentStyle(.spread)
        .lineLimit(1)
    }
}
