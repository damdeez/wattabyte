import SwiftUI

/// Puts the label at the leading edge and the content at the trailing edge, as forms do.
struct SpreadLabeledContentStyle: LabeledContentStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.label
            Spacer()
            configuration.content
        }
        .accessibilityElement(children: .contain)
    }
}

extension LabeledContentStyle where Self == SpreadLabeledContentStyle {
    static var spread: SpreadLabeledContentStyle {
        SpreadLabeledContentStyle()
    }
}
