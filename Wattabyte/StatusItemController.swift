import AppKit
import Observation
import PowerKit
import SwiftUI

/// Owns the menu bar item: a left click opens the dashboard, a right click switches what it shows.
final class StatusItemController: NSObject {
    /// Slightly smaller than the system's menu bar text, so the number stays in the background.
    private static let fontSize: CGFloat = 12

    private let monitor: PowerMonitor
    private let loadMonitor: LoadMonitor
    private let memoryMonitor: MemoryMonitor
    private let appUseMonitor: AppUseMonitor
    private let preferences: Preferences
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let panel = DropdownPanel()
    private var contentUpdates: Task<Void, Never>?
    private var outsideClickMonitor: Any?

    init(
        monitor: PowerMonitor,
        loadMonitor: LoadMonitor,
        memoryMonitor: MemoryMonitor,
        appUseMonitor: AppUseMonitor,
        preferences: Preferences
    ) {
        self.monitor = monitor
        self.loadMonitor = loadMonitor
        self.memoryMonitor = memoryMonitor
        self.appUseMonitor = appUseMonitor
        self.preferences = preferences
        super.init()
        configureStatusItem()
        panel.onCancel = { [weak self] in
            self?.endSession()
        }
        observeContent()
    }

    private func configureStatusItem() {
        statusItem.expandedInterfaceDelegate = self

        guard let button = statusItem.button else {
            return
        }
        button.font = .monospacedDigitSystemFont(ofSize: Self.fontSize, weight: .regular)
        button.toolTip = String(localized: "Right-click to switch between battery, power, and power + memory")
        button.target = self
        button.action = #selector(switchDisplayMode)
        button.sendAction(on: .rightMouseUp)
    }

    private func makeDashboard(maximumHeight: CGFloat) -> some View {
        DashboardView(
            monitor: monitor,
            loadMonitor: loadMonitor,
            memoryMonitor: memoryMonitor,
            appUseMonitor: appUseMonitor,
            preferences: preferences,
            maximumHeight: maximumHeight
        )
        // The dropdown would stay in front of the browser.
        .environment(
            \.openURL,
            OpenURLAction { [weak self] _ in
                self?.endSession()
                return .systemAction
            }
        )
    }

    private func observeContent() {
        let contents = Observations { [monitor, memoryMonitor, preferences] in
            StatusItemContent(snapshot: monitor.snapshot, memory: memoryMonitor.use, mode: preferences.displayMode)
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
        // These are template images, so the menu bar tints them for light and dark.
        if content.lines.count == 1, let line = content.lines.first {
            button.image = NSImage(systemSymbolName: line.symbolName, accessibilityDescription: nil)
            button.title = line.text
            button.imagePosition = .imageLeading
        } else {
            button.image = .stacked(content.lines)
            button.title = ""
            button.imagePosition = .imageOnly
        }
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
        panel.open(makeDashboard(maximumHeight: panel.maximumHeight(below: itemWindow)), below: itemWindow)
        startMonitoringOutsideClicks()
    }

    func statusItemDidEndExpandedInterfaceSession(_ statusItem: NSStatusItem, animated: Bool) {
        stopMonitoringOutsideClicks()
        panel.dismiss(animated: animated) { [monitor] in
            monitor.updateRate = .background
        }
    }
}
