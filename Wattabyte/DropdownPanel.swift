import AppKit
import SwiftUI

/// A window that looks and sits like the dropdowns of the system's own menu bar items.
///
/// `NSPopover` always draws an arrow and brings its own corners, so it can't match them.
final class DropdownPanel: NSPanel {
    // Measured from the system's battery dropdown.
    private static let cornerRadius: CGFloat = 16
    private static let menuBarSpacing: CGFloat = 1
    /// Kept free next to the screen's edges when the item is too close to one.
    private static let screenMargin: CGFloat = 8

    /// Called when Esc is pressed, since closing is up to the menu bar item.
    var onCancel: (() -> Void)?

    /// The item's frame on screen, while the panel is open.
    private var anchor: NSRect?

    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        level = .popUpMenu
        collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary, .transient]
        animationBehavior = .none
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        delegate = self
    }

    /// Borderless windows refuse this by default, which would disable the keyboard.
    override var canBecomeKey: Bool { true }

    /// SwiftUI's `onExitCommand` only works while a view has focus, which none has at first.
    override func cancelOperation(_ sender: Any?) {
        onCancel?()
    }

    /// The space between a menu bar item and the bottom of its screen.
    func maximumHeight(below item: NSWindow) -> CGFloat {
        guard let screen = item.screen else {
            return .infinity
        }
        // The panel goes in front of the Dock, so the Dock takes no space away.
        return item.frame.minY - Self.menuBarSpacing - screen.frame.minY - Self.screenMargin
    }

    func open(_ content: some View, below item: NSWindow) {
        let hostingController = NSHostingController(
            rootView: content.glassEffect(.regular, in: .rect(cornerRadius: Self.cornerRadius))
        )
        hostingController.sizingOptions = .preferredContentSize
        contentViewController = hostingController
        setContentSize(hostingController.view.fittingSize)

        anchor = item.frame
        moveToAnchor(on: item.screen)
        alphaValue = 1
        makeKeyAndOrderFront(nil)
    }

    /// Calls `completion` once the panel is gone, unless it was opened again while fading out.
    func dismiss(animated: Bool, completion: @escaping @MainActor () -> Void) {
        anchor = nil
        NSAnimationContext.runAnimationGroup { context in
            context.duration = animated ? 0.15 : 0
            animator().alphaValue = 0
        } completionHandler: { [weak self] in
            MainActor.assumeIsolated {
                guard let self, self.anchor == nil else {
                    return
                }
                self.orderOut(nil)
                // A hidden window keeps rendering its views, so only keep them while it's open.
                self.contentViewController = nil
                completion()
            }
        }
    }

    private func moveToAnchor(on screen: NSScreen?) {
        guard let anchor else {
            return
        }
        var x = anchor.minX
        if let bounds = screen?.visibleFrame.insetBy(dx: Self.screenMargin, dy: 0) {
            x = max(bounds.minX, min(x, bounds.maxX - frame.width))
        }
        setFrameTopLeftPoint(NSPoint(x: x, y: anchor.minY - Self.menuBarSpacing))
    }
}

extension DropdownPanel: NSWindowDelegate {
    /// Keeps the top edge in place when the content grows or shrinks.
    func windowDidResize(_ notification: Notification) {
        moveToAnchor(on: screen)
        invalidateShadow()
    }
}
