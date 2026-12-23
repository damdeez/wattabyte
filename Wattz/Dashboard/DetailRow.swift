import SwiftUI

/// A label and its value. Shows nothing when the Mac or charger doesn't report the value.
struct DetailRow: View {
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
