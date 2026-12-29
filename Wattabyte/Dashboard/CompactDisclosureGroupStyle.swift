import SwiftUI

/// A small toggle that stands apart from the rows around it, with its content lined up with those rows.
struct CompactDisclosureGroupStyle: DisclosureGroupStyle {
    func makeBody(configuration: Configuration) -> some View {
        Toggle(configuration: configuration)

        if configuration.isExpanded {
            configuration.content
        }
    }

    private struct Toggle: View {
        let configuration: Configuration
        @State private var isHovered = false

        var body: some View {
            Button {
                configuration.isExpanded.toggle()
            } label: {
                HStack(spacing: 4) {
                    configuration.label
                    Image(systemName: "chevron.right")
                        .imageScale(.small)
                        .rotationEffect(.degrees(configuration.isExpanded ? 90 : 0))
                        .accessibilityHidden(true)
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(isHovered ? .primary : .secondary)
                .padding(.vertical, 4)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .onHover { isHovered = $0 }
            .accessibilityValue(configuration.isExpanded ? Text("Expanded") : Text("Collapsed"))
        }
    }
}

extension DisclosureGroupStyle where Self == CompactDisclosureGroupStyle {
    static var compact: CompactDisclosureGroupStyle {
        CompactDisclosureGroupStyle()
    }
}
