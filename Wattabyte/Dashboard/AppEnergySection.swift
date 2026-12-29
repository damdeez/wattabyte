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
                        AppRow(app: use.app, value: use.watts.formattedAsWatts(fractionDigits: 1))
                    }
                }
            }
        }
        .help("Estimated average over the last minute")
    }
}
