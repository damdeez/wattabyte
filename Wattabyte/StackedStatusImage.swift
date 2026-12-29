import AppKit
import PowerKit

extension NSImage {
    private static let stackedFontSize: CGFloat = 9
    private static let stackedSymbolSize: CGFloat = 7.5
    private static let stackedLineHeight: CGFloat = 10
    private static let stackedSpacing: CGFloat = 3

    /// Draws lines of small text above each other, because a menu bar button only has room for one title.
    static func stacked(_ lines: [StatusItemContent.Line]) -> NSImage {
        let configuration = NSImage.SymbolConfiguration(pointSize: stackedSymbolSize, weight: .medium)
        let symbols = lines.map {
            NSImage(systemSymbolName: $0.symbolName, accessibilityDescription: nil)?
                .withSymbolConfiguration(configuration)
        }
        let texts = lines.map {
            NSAttributedString(
                string: $0.text,
                attributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: stackedFontSize, weight: .medium)]
            )
        }
        let symbolWidth = symbols.compactMap { $0?.size.width }.max() ?? 0
        let textWidth = texts.map { $0.size().width }.max() ?? 0
        let size = NSSize(
            width: (symbolWidth + stackedSpacing + textWidth).rounded(.up),
            height: stackedLineHeight * CGFloat(lines.count)
        )

        let image = NSImage(size: size, flipped: false) { bounds in
            for (index, (symbol, text)) in zip(symbols, texts).enumerated() {
                let middle = bounds.maxY - stackedLineHeight * (CGFloat(index) + 0.5)
                if let symbol {
                    let origin = NSPoint(
                        x: (symbolWidth - symbol.size.width) / 2,
                        y: middle - symbol.size.height / 2
                    )
                    symbol.draw(in: NSRect(origin: origin, size: symbol.size))
                }
                // Lined up at the trailing edge, so the units stay in place.
                let textSize = text.size()
                text.draw(at: NSPoint(x: bounds.maxX - textSize.width, y: middle - textSize.height / 2))
            }
            return true
        }
        image.isTemplate = true
        return image
    }
}
