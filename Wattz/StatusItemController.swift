import AppKit
import Observation
import PowerKit
import SwiftUI

/// Owns the menu bar item: a left click opens the dashboard, a right click switches what it shows.
final class StatusItemController: NSObject {
    /// Slightly smaller than the system's menu bar text, so the number stays in the background.
    private static let fontSize: CGFloat = 12

    private let monitor: PowerMonitor
    private let appEnergyMonitor: AppEnergyMonitor
    private let preferences: Preferences
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let panel = DropdownPanel()
    private var contentUpdates: Task<Void, Never>?
    private var outsideClickMonitor: Any?

    init(monitor: PowerMonitor, appEnergyMonitor: AppEnergyMonitor, preferences: Preferences) {
        self.monitor = monitor
        self.appEnergyMonitor = appEnergyMonitor
        self.preferences = preferences
        super.init()
        configureStatusItem()
        observeContent()
    }

    private func configureStatusItem() {
        statusItem.expandedInterfaceDelegate = self

        guard let button = statusItem.button else {
            return
        }
        button.imagePosition = .imageLeading
        button.font = .monospacedDigitSystemFont(ofSize: Self.fontSize, weight: .regular)
        button.toolTip = String(localized: "Right-click to switch between battery and power")
        button.target = self
        button.action = #selector(switchDisplayMode)
        button.sendAction(on: .rightMouseUp)
    }

    private func makeDashboard() -> some View {
        DashboardView(monitor: monitor, appEnergyMonitor: appEnergyMonitor, preferences: preferences)
            .onExitCommand { [weak self] in
                self?.endSession()
            }
    }

    private func observeContent() {
        let contents = Observations { [monitor, preferences] in
            StatusItemContent(snapshot: monitor.snapshot, mode: preferences.displayMode)
        }
        contentUpdates = Task { [weak self] in
            var current: StatusItemContent?
            for await content in contents where content != current {
                self?.show(content)
                current = content
            }
        }
    }

    private func show(_ content: StatusItemContent) {
        guard let button = statusItem.button else {
            return
        }
        // Symbols are template images, so the menu bar tints them for light and dark.
        button.image = NSImage(systemSymbolName: content.symbolName, accessibilityDescription: nil)
        button.title = content.title
        button.setAccessibilityLabel(content.accessibilityLabel)
    }

    @objc private func switchDisplayMode() {
        preferences.displayMode = preferences.displayMode.next
    }

    private func endSession() {
        statusItem.expandedInterfaceSession?.cancel()
    }

    /// The system leaves closing to the app, so clicks outside the panel are watched for here.
    private func startMonitoringOutsideClicks() {
        outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] _ in
            self?.endSession()
        }
    }

    private func stopMonitoringOutsideClicks() {
        if let outsideClickMonitor {
            NSEvent.removeMonitor(outsideClickMonitor)
        }
        outsideClickMonitor = nil
    }
}

extension StatusItemController: NSStatusItemExpandedInterfaceDelegate {
    func statusItem(
        _ statusItem: NSStatusItem,
        didBegin expandedInterfaceSession: NSStatusItemExpandedInterfaceSession
    ) {
        guard let itemWindow = statusItem.button?.window else {
            return
        }
        monitor.updateRate = .live
        panel.open(makeDashboard(), below: itemWindow)
        startMonitoringOutsideClicks()
    }

    func statusItemDidEndExpandedInterfaceSession(_ statusItem: NSStatusItem, animated: Bool) {
        stopMonitoringOutsideClicks()
        panel.dismiss(animated: animated) { [monitor] in
            monitor.updateRate = .background
        }
    }
}
