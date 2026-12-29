import AppKit
import PowerKit
import SwiftUI

/// An app with its icon, and how much it uses of something.
struct AppRow: View {
    let app: RunningApp
    let value: String

    var body: some View {
        LabeledContent {
            Text(value)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        } label: {
            HStack(spacing: 6) {
                if let icon = NSRunningApplication(processIdentifier: app.processID)?.icon {
                    Image(nsImage: icon)
                        .resizable()
                        .frame(width: 18, height: 18)
                        .accessibilityHidden(true)
                }
                Text(app.name)
            }
        }
        .labeledContentStyle(.spread)
        .lineLimit(1)
    }
}
